class AddUnitCostToStockMovements < ActiveRecord::Migration[8.1]
  def change
    # Cost per litre for entries that carry their own cost (opening stock). Purchases take
    # their cost from the purchase; everything else is valued at the tank's moving average.
    add_column :stock_movements, :unit_cost, :decimal, precision: 12, scale: 4
    add_check_constraint :stock_movements, "unit_cost IS NULL OR unit_cost >= 0", name: "stock_movements_unit_cost_not_negative"
  end
end
