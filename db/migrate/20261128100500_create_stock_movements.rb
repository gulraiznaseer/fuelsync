class CreateStockMovements < ActiveRecord::Migration[8.1]
  def change
    # Ledger of every change to a tank's stock. tanks.current_stock_litres is the running total.
    create_table :stock_movements do |t|
      t.references :company, null: false, foreign_key: true
      t.references :tank, null: false, foreign_key: true
      t.references :created_by, foreign_key: { to_table: :users }
      t.references :source, polymorphic: true
      t.string :kind, null: false
      t.decimal :quantity_litres, precision: 12, scale: 2, null: false
      t.decimal :balance_after_litres, precision: 12, scale: 2, null: false
      t.datetime :occurred_at, null: false
      t.string :note

      t.datetime :created_at, null: false
    end
    add_index :stock_movements, [ :tank_id, :occurred_at ]
    add_index :stock_movements, :occurred_at
    add_index :stock_movements, :kind
    add_check_constraint :stock_movements,
      "kind IN ('opening', 'purchase', 'sale', 'dip_adjustment', 'tank_return', 'correction')",
      name: "stock_movements_kind_valid"
    add_check_constraint :stock_movements, "balance_after_litres >= 0", name: "stock_movements_balance_not_negative"
  end
end
