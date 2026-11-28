# Edits a purchase. If received litres or the tank change, stock is corrected with
# ledger entries so the history stays traceable.
module Purchases
  class Update < ApplicationService
    def initialize(purchase:, attributes:, user:)
      @purchase = purchase
      @attributes = attributes
      @user = user
    end

    def call
      old_tank_id = @purchase.tank_id
      old_litres = @purchase.received_litres
      @purchase.assign_attributes(@attributes)
      @purchase.station = @purchase.tank&.station
      return Result.fail(@purchase, @purchase.errors.full_messages) unless @purchase.valid?

      with_transaction(@purchase) do
        tanks = Tank.lock.where(id: [ old_tank_id, @purchase.tank_id ].uniq).order(:id).index_by(&:id)
        note = "Purchase ##{@purchase.id} edited"

        if old_tank_id == @purchase.tank_id
          delta = @purchase.received_litres - old_litres
          tanks[old_tank_id].apply_movement!(delta, kind: "correction", source: @purchase, user: @user, note: note) unless delta.zero?
        else
          tanks[old_tank_id].apply_movement!(-old_litres, kind: "correction", source: @purchase, user: @user, note: note)
          tanks[@purchase.tank_id].apply_movement!(@purchase.received_litres, kind: "correction", source: @purchase, user: @user, note: note)
        end

        @purchase.save!
        Result.ok(@purchase)
      end
    end
  end
end
