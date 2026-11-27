class CreateStations < ActiveRecord::Migration[8.1]
  def change
    create_table :stations do |t|
      t.references :company, null: false, foreign_key: true
      t.string :name, null: false
      t.string :city, null: false
      t.string :address
      t.string :phone
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :stations, "company_id, lower(name)", unique: true, name: "index_stations_on_company_and_lower_name"
  end
end
