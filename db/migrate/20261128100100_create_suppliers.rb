class CreateSuppliers < ActiveRecord::Migration[8.1]
  def change
    create_table :suppliers do |t|
      t.references :company, null: false, foreign_key: true
      t.string :name, null: false
      t.string :phone
      t.string :address
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :suppliers, "company_id, lower(name)", unique: true, name: "index_suppliers_on_company_and_lower_name"
  end
end
