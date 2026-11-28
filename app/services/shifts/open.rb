# Opens a shift for an attendant on the chosen nozzles.
# Opening meters come from each nozzle's last closing; only users allowed to modify records may override them.
# Each nozzle's price is snapshotted from the price effective on the shift's start date.
# Idempotent on client_uuid (safe to resubmit).
module Shifts
  class Open < ApplicationService
    def initialize(station:, user:, opened_by:, nozzle_ids:, opening_meters: {}, client_uuid: nil, notes: nil)
      @station = station
      @user = user
      @opened_by = opened_by
      @nozzle_ids = Array(nozzle_ids).compact_blank.map(&:to_i).uniq
      @opening_meters = opening_meters.to_h.transform_keys(&:to_i)
      @client_uuid = client_uuid.presence
      @notes = notes
    end

    def call
      if @client_uuid && (existing = Shift.find_by(client_uuid: @client_uuid))
        return Result.ok(existing)
      end

      now = Time.current
      shift = Shift.new(station: @station, user: @user, opened_by: @opened_by, started_at: now,
                        price_date: now.to_date, notes: @notes, client_uuid: @client_uuid)
      shift.errors.add(:base, "Select at least one nozzle") if @nozzle_ids.empty?
      return Result.fail(shift, shift.errors.full_messages) if shift.errors.any?

      nozzles = Nozzle.for_station(@station).active.includes(tank: :fuel_type).where(id: @nozzle_ids).to_a
      return Result.fail(shift, [ "One or more nozzles are not available at this station" ]) if nozzles.size != @nozzle_ids.size

      nozzles.each do |nozzle|
        price = FuelPrice.for(station: @station, fuel_type: nozzle.tank.fuel_type, on: shift.price_date)
        unless price
          shift.errors.add(:base, "No price set for #{nozzle.tank.fuel_type.name} on #{shift.price_date}. Set the fuel price first.")
          next
        end
        shift.nozzle_readings.build(nozzle: nozzle, opening_meter: opening_meter_for(nozzle), rate_per_litre: price.price_per_litre)
      end
      return Result.fail(shift, shift.errors.full_messages) if shift.errors.any?

      with_transaction(shift) do
        shift.save!
        Result.ok(shift)
      end
    rescue ActiveRecord::RecordNotUnique
      Result.fail(shift, [ "#{@user.name} already has an open shift, or a nozzle is already in another open shift" ])
    end

    private

    def opening_meter_for(nozzle)
      override = @opening_meters[nozzle.id]
      return nozzle.last_meter if override.blank? || !@opened_by.can_modify_records?

      override.to_d
    end
  end
end
