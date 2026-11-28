# Deletes a purchase and removes its litres from the tank (blocked if that stock was already sold).
module Purchases
  class Destroy < ApplicationService
    def initialize(purchase:, user:)
      @purchase = purchase
      @user = user
    end

    def call
      with_transaction(@purchase) do
        tank = Tank.lock.find(@purchase.tank_id)
        tank.apply_movement!(-@purchase.received_litres, kind: "correction", user: @user,
                             note: "Purchase ##{@purchase.id} (invoice #{@purchase.invoice_number || '—'}) deleted")
        @purchase.destroy!
        Result.ok(@purchase)
      end
    end
  end
end
