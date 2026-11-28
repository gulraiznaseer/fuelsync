# Moving weighted average cost for one tank, by replaying its stock ledger in order.
# - Opening stock uses its own unit_cost; purchases use the purchase's cost per received litre.
# - Every other inflow (dip gain, tank return, correction) and every outflow uses the current average.
# Replaying (instead of storing costs) means edits to purchases are always reflected.
class TankCosting
  Entry = Data.define(:movement, :unit_cost, :value, :average_after, :litres_after)

  def initialize(tank, movements: nil)
    @tank = tank
    @movements = movements
  end

  def entries
    @entries ||= begin
      litres = 0.to_d
      average = 0.to_d
      movements.map do |movement|
        quantity = movement.quantity_litres.to_d
        if quantity.positive?
          cost = inflow_cost(movement) || average
          new_litres = litres + quantity
          average = new_litres.zero? ? 0.to_d : ((litres * average) + (quantity * cost)) / new_litres
          litres = new_litres
          Entry.new(movement: movement, unit_cost: cost, value: (quantity * cost).round(2), average_after: average, litres_after: litres)
        else
          litres += quantity
          Entry.new(movement: movement, unit_cost: average, value: (quantity * average).round(2), average_after: average, litres_after: litres)
        end
      end
    end
  end

  # Current average cost per litre (or as of a moment).
  def average_cost(at: nil)
    list = at ? entries.select { |e| e.movement.occurred_at <= at } : entries
    list.last&.average_after || 0.to_d
  end

  def stock_value(at: nil)
    list = at ? entries.select { |e| e.movement.occurred_at <= at } : entries
    last = list.last
    last ? (last.litres_after * last.average_after).round(2) : 0.to_d
  end

  private

  def movements
    @movements || @tank.stock_movements.chronological.includes(:source).to_a
  end

  def inflow_cost(movement)
    return movement.unit_cost if movement.unit_cost
    return movement.source.unit_cost if movement.source.is_a?(FuelPurchase)

    nil
  end
end
