class CreateTanks < ActiveRecord::Migration[8.1]
  def change
    create_table :tanks do |t|
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.references :fuel_type, null: false, foreign_key: true
      t.string :label, null: false
      t.decimal :capacity_litres, precision: 12, scale: 2, null: false
      t.decimal :current_stock_litres, precision: 12, scale: 2, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :tanks, "station_id, lower(label)", unique: true, name: "index_tanks_on_station_and_lower_label"
    add_check_constraint :tanks, "capacity_litres > 0", name: "tanks_capacity_positive"
    add_check_constraint :tanks, "current_stock_litres >= 0", name: "tanks_stock_not_negative"
    add_check_constraint :tanks, "current_stock_litres <= capacity_litres", name: "tanks_stock_within_capacity"
  end
end
