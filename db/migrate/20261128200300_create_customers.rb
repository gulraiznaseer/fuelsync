class CreateCustomers < ActiveRecord::Migration[8.1]
  def change
    create_table :customers do |t|
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.string :name, null: false
      t.string :phone
      t.string :address
      # NULL for normal customers; "tank_return" for the built-in customer used to return test fuel.
      t.string :system_kind
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :customers, "station_id, lower(name)", unique: true, name: "index_customers_on_station_and_lower_name"
    add_index :customers, [ :station_id, :system_kind ], unique: true, where: "system_kind IS NOT NULL"
    add_check_constraint :customers, "system_kind IS NULL OR system_kind = 'tank_return'", name: "customers_system_kind_valid"
  end
end
