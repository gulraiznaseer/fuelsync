# Records a dip. The tank's current stock becomes the book figure, and stock is set to the dip.
# The difference is posted to the ledger as a dip adjustment.
module TankReadings
  class Record < ApplicationService
    def initialize(reading:, user:)
      @reading = reading
      @reading.recorded_by = user
      @reading.read_at = Time.current
      @user = user
    end

    def call
      return Result.fail(@reading, [ "Tank must exist" ]) unless @reading.tank

      with_transaction(@reading) do
        tank = Tank.lock.find(@reading.tank_id)
        @reading.book_litres = tank.current_stock_litres
        @reading.save!
        variance = @reading.dip_litres - @reading.book_litres
        unless variance.zero?
          tank.apply_movement!(variance, kind: "dip_adjustment", source: @reading, user: @user,
                               occurred_at: @reading.read_at, note: "Dip #{@reading.dip_litres.to_s('F')} L")
        end
        Result.ok(@reading)
      end
    end
  end
end
