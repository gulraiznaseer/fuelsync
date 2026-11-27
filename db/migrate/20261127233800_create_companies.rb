class CreateCompanies < ActiveRecord::Migration[8.1]
  def change
    create_table :companies do |t|
      t.string :name, null: false
      t.string :phone
      t.string :address
      t.integer :max_stations, null: false, default: 1
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :companies, "lower(name)", unique: true, name: "index_companies_on_lower_name"
    add_check_constraint :companies, "max_stations >= 1", name: "companies_max_stations_positive"
  end
end
