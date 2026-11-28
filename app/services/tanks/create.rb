# Creates a tank, optionally with fuel already in it (posted as an opening ledger entry).
module Tanks
  class Create < ApplicationService
    def initialize(tank:, opening_stock:, user:)
      @tank = tank
      @opening_stock = opening_stock.to_s.strip.presence&.to_d || 0.to_d
      @user = user
    end

    def call
      if @opening_stock.negative?
        @tank.errors.add(:base, "Opening stock can't be negative")
        return Result.fail(@tank, @tank.errors.full_messages)
      end
      return Result.fail(@tank, @tank.errors.full_messages) unless @tank.valid?

      with_transaction(@tank) do
        @tank.save!
        @tank.apply_movement!(@opening_stock, kind: "opening", user: @user, note: "Opening stock") if @opening_stock.positive?
        Result.ok(@tank)
      end
    end
  end
end
