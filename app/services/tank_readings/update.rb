# Corrects a dip figure. Stock moves by the change in the dip (the book figure stays as it was).
module TankReadings
  class Update < ApplicationService
    def initialize(reading:, attributes:, user:)
      @reading = reading
      @attributes = attributes.slice(:dip_litres, :notes)
      @user = user
    end

    def call
      old_dip = @reading.dip_litres
      @reading.assign_attributes(@attributes)
      return Result.fail(@reading, @reading.errors.full_messages) unless @reading.valid?

      with_transaction(@reading) do
        tank = Tank.lock.find(@reading.tank_id)
        delta = @reading.dip_litres - old_dip
        unless delta.zero?
          tank.apply_movement!(delta, kind: "correction", source: @reading, user: @user,
                               note: "Dip ##{@reading.id} changed from #{old_dip.to_s('F')} L")
        end
        @reading.save!
        Result.ok(@reading)
      end
    end
  end
end
