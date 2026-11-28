class CreateFuelPrices < ActiveRecord::Migration[8.1]
  def change
    create_table :fuel_prices do |t|
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.references :fuel_type, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.decimal :price_per_litre, precision: 10, scale: 2, null: false
      t.date :effective_from, null: false

      t.timestamps
    end
    add_index :fuel_prices, :effective_from
    add_index :fuel_prices, [ :station_id, :fuel_type_id, :effective_from ], unique: true, name: "index_fuel_prices_unique_per_day"
    add_check_constraint :fuel_prices, "price_per_litre > 0", name: "fuel_prices_price_positive"
  end
end
