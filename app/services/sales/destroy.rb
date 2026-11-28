module Sales
  class Destroy < ApplicationService
    def initialize(sale:, user:)
      @sale = sale
      @user = user
    end

    def call
      shift = @sale.shift
      with_transaction(@sale) do
        if shift.closed? && @sale.tank_return?
          Tank.lock.find(@sale.nozzle.tank_id).apply_movement!(-@sale.litres, kind: "correction", user: @user,
                                                               note: "Tank return sale ##{@sale.id} deleted")
        end
        @sale.destroy!
        Shifts::Recalculate.call(shift)
        Result.ok(@sale)
      end
    rescue Shifts::Recalculate::SettledDueError => e
      Result.fail(@sale, [ e.message ])
    end
  end
end
