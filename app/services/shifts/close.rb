# Closes a shift:
#  1. records closing meters (must be >= opening),
#  2. reduces each tank by the metered litres (row-locked), and puts tank-return litres back,
#  3. snapshots the reconciliation (meter amount − credit − card = expected cash),
#  4. a cash shortage becomes a staff due against the attendant; an excess stays with the attendant.
module Shifts
  class Close < ApplicationService
    def initialize(shift:, closing_meters:, cash_submitted:, user:, notes: nil)
      @shift = shift
      @closing_meters = closing_meters.to_h.transform_keys(&:to_i)
      @cash_submitted = cash_submitted
      @user = user
      @notes = notes
    end

    def call
      return Result.fail(@shift, [ "Shift is already closed" ]) if @shift.closed?
      return Result.fail(@shift, [ "Enter the cash handed over" ]) if @cash_submitted.blank?
      return Result.fail(@shift, [ "Cash handed over can't be negative" ]) if @cash_submitted.to_d.negative?

      readings = @shift.nozzle_readings.includes(nozzle: :tank).to_a
      errors = assign_closing_meters(readings)
      return Result.fail(@shift, errors) if errors.any?

      with_transaction(@shift) do
        @shift.lock!
        raise Failure, "Shift is already closed" if @shift.closed?

        readings.each(&:save!)
        move_stock(readings)
        snapshot!
        record_shortage!
        Result.ok(@shift)
      end
    end

    private

    def assign_closing_meters(readings)
      readings.filter_map do |reading|
        value = @closing_meters[reading.id]
        if value.blank?
          "Closing meter is missing for #{reading.nozzle.name}"
        else
          reading.closing_meter = value.to_d
          "#{reading.nozzle.name}: closing meter must be at least the opening meter (#{reading.opening_meter.to_s('F')})" unless reading.valid?
        end
      end
    end

    def move_stock(readings)
      tank_ids = readings.map { |r| r.nozzle.tank_id }.uniq.sort
      tanks = Tank.lock.where(id: tank_ids).order(:id).index_by(&:id)

      readings.each do |reading|
        next unless reading.litres.positive?

        tanks[reading.nozzle.tank_id].apply_movement!(-reading.litres, kind: "sale", source: reading, user: @user,
                                                      note: "Shift ##{@shift.id} · #{reading.nozzle.name}")
      end

      @shift.sales.credit.includes(:customer, :nozzle).select(&:tank_return?).each do |sale|
        tank = tanks[sale.nozzle.tank_id] || Tank.lock.find(sale.nozzle.tank_id)
        tank.apply_movement!(sale.litres, kind: "tank_return", source: sale, user: @user, note: "Tank return · shift ##{@shift.id}")
      end
    end

    def snapshot!
      rec = Reconciliation.new(@shift)
      @shift.update!(
        ended_at: Time.current, closed_by: @user, notes: [ @shift.notes, @notes ].compact_blank.join("\n").presence,
        meter_litres: rec.meter_litres, meter_amount: rec.meter_amount, credit_amount: rec.credit_amount,
        card_amount: rec.card_amount, expense_amount: rec.expense_amount, expected_cash: rec.expected_cash, cash_submitted: @cash_submitted.to_d,
        cash_difference: rec.cash_difference(@cash_submitted)
      )
    end

    def record_shortage!
      return unless @shift.short?

      StaffDue.create!(station: @shift.station, user: @shift.user, shift: @shift, amount: -@shift.cash_difference,
                       note: "Cash short on shift ##{@shift.id} (#{@shift.started_at.to_date})")
    end
  end
end
