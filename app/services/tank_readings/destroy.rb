# Deletes a dip and reverses its adjustment.
module TankReadings
  class Destroy < ApplicationService
    def initialize(reading:, user:)
      @reading = reading
      @user = user
    end

    def call
      with_transaction(@reading) do
        tank = Tank.lock.find(@reading.tank_id)
        variance = @reading.variance_litres
        unless variance.zero?
          tank.apply_movement!(-variance, kind: "correction", user: @user, note: "Dip ##{@reading.id} deleted")
        end
        @reading.destroy!
        Result.ok(@reading)
      end
    end
  end
end
