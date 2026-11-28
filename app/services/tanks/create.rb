# Creates a tank, optionally with fuel already in it (posted as an opening ledger entry).
module Tanks
  class Create < ApplicationService
    def initialize(tank:, opening_stock:, user:, opening_cost: nil)
      @tank = tank
      @opening_stock = opening_stock.to_s.strip.presence&.to_d || 0.to_d
      @opening_cost = opening_cost.to_s.strip.presence&.to_d
      @user = user
    end

    def call
      if @opening_stock.negative?
        @tank.errors.add(:base, "Opening stock can't be negative")
        return Result.fail(@tank, @tank.errors.full_messages)
      end
      if @opening_stock.positive? && !@opening_cost&.positive?
        @tank.errors.add(:base, "Enter the cost per litre of the opening stock")
        return Result.fail(@tank, @tank.errors.full_messages)
      end
      return Result.fail(@tank, @tank.errors.full_messages) unless @tank.valid?

      with_transaction(@tank) do
        @tank.save!
        if @opening_stock.positive?
          @tank.apply_movement!(@opening_stock, kind: "opening", user: @user, unit_cost: @opening_cost,
                                note: "Opening stock @ #{@opening_cost.to_s('F')}/L")
        end
        Result.ok(@tank)
      end
    end
  end
end
