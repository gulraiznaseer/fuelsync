class CreateFuelTypes < ActiveRecord::Migration[8.1]
  def change
    # Global list managed by super admin (not tenant-scoped).
    create_table :fuel_types do |t|
      t.string :name, null: false
      t.string :unit, null: false, default: "litre"
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :fuel_types, "lower(name)", unique: true, name: "index_fuel_types_on_lower_name"
  end
end
