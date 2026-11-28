# Records a tanker delivery: saves the purchase and adds the received litres to the tank,
# all in one transaction with the tank row locked.
module Purchases
  class Create < ApplicationService
    # Builds an unsaved purchase; the station always comes from the chosen tank.
    def self.build(attributes)
      FuelPurchase.new(attributes).tap { |p| p.station = p.tank&.station }
    end

    def initialize(purchase:, user:)
      @purchase = purchase
      @purchase.created_by = user
      @user = user
    end

    def call
      return Result.fail(@purchase, @purchase.errors.full_messages) unless @purchase.valid?

      with_transaction(@purchase) do
        tank = Tank.lock.find(@purchase.tank_id)
        @purchase.save!
        tank.apply_movement!(@purchase.received_litres, kind: "purchase", source: @purchase, user: @user,
                             occurred_at: @purchase.purchased_on.in_time_zone.change(hour: 12),
                             note: "Invoice #{@purchase.invoice_number || '—'} from #{@purchase.supplier.name}")
        Result.ok(@purchase)
      end
    end
  end
end
