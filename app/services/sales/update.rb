# Corrects a sale (users allowed to modify records). Recalculates litres/amount, re-snapshots a
# closed shift, and moves stock if a tank return on a closed shift changed.
module Sales
  class Update < ApplicationService
    def initialize(sale:, attributes:, user:)
      @sale = sale
      @attributes = attributes.to_h.symbolize_keys
      @user = user
    end

    def call
      old_return_litres = @sale.tank_return? ? @sale.litres : 0.to_d
      old_tank_id = @sale.nozzle.tank_id

      @sale.assign_attributes(@attributes.slice(:customer_id, :card_machine_id, :vehicle_number, :invoice_number, :batch_number))
      litres = @attributes[:litres].presence
      amount = @attributes[:amount].presence
      if litres
        @sale.litres = litres.to_d.round(2)
        @sale.amount = (@sale.litres * @sale.rate_per_litre).round(2)
      elsif amount
        @sale.amount = amount.to_d.round(2)
        @sale.litres = (@sale.amount / @sale.rate_per_litre).round(2)
      end
      return Result.fail(@sale, @sale.errors.full_messages) unless @sale.valid?

      with_transaction(@sale) do
        @sale.save!
        if @sale.shift.closed?
          new_return_litres = @sale.tank_return? ? @sale.litres : 0.to_d
          delta = new_return_litres - old_return_litres
          unless delta.zero?
            Tank.lock.find(old_tank_id).apply_movement!(delta, kind: "correction", source: @sale, user: @user,
                                                        note: "Tank return on sale ##{@sale.id} corrected")
          end
          Shifts::Recalculate.call(@sale.shift)
        end
        Result.ok(@sale)
      end
    rescue Shifts::Recalculate::SettledDueError => e
      Result.fail(@sale, [ e.message ])
    end
  end
end
