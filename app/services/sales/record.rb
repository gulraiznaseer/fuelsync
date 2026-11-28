# Records a credit or card sale in an open shift. Enter litres OR amount; the other is calculated
# from the shift's price for that nozzle. Stock is not touched (it is reduced at shift close).
# Idempotent on client_uuid.
module Sales
  class Record < ApplicationService
    def initialize(shift:, attributes:, user:)
      @shift = shift
      @attributes = attributes.to_h.symbolize_keys
      @user = user
    end

    def call
      uuid = @attributes[:client_uuid].presence
      if uuid && (existing = Sale.find_by(client_uuid: uuid))
        return Result.ok(existing)
      end

      sale = @shift.sales.build(@attributes.slice(:nozzle_id, :customer_id, :card_machine_id, :payment_method,
                                                  :vehicle_number, :invoice_number, :batch_number))
      sale.client_uuid = uuid
      sale.created_by = @user
      sale.occurred_at = Time.current

      return Result.fail(sale, [ "Shift is closed" ]) if @shift.closed?

      reading = @shift.nozzle_readings.find { |r| r.nozzle_id == sale.nozzle_id }
      return Result.fail(sale, [ "Select a nozzle from this shift" ]) unless reading

      sale.rate_per_litre = reading.rate_per_litre
      apply_quantities(sale, @attributes[:litres], @attributes[:amount])
      return Result.fail(sale, sale.errors.full_messages) if sale.errors.any?

      with_transaction(sale) do
        sale.save!
        Result.ok(sale)
      end
    end

    private

    def apply_quantities(sale, litres, amount)
      litres = litres.presence&.to_d
      amount = amount.presence&.to_d
      rate = sale.rate_per_litre

      if litres&.positive?
        sale.litres = litres.round(2)
        sale.amount = (sale.litres * rate).round(2)
      elsif amount&.positive?
        sale.amount = amount.round(2)
        sale.litres = (sale.amount / rate).round(2)
      else
        sale.errors.add(:base, "Enter litres or amount")
      end
    end
  end
end
