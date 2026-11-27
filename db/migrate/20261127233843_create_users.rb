class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.references :company, foreign_key: true
      t.references :station, foreign_key: true
      t.string :name, null: false
      t.string :email_address, null: false
      t.string :phone
      t.string :password_digest, null: false
      t.string :role, null: false
      t.boolean :active, null: false, default: true
      t.boolean :can_modify_records, null: false, default: false

      t.timestamps
    end
    add_index :users, :email_address, unique: true
    add_index :users, :role

    add_check_constraint :users, "role IN ('super_admin', 'admin', 'manager', 'attendant')", name: "users_role_valid"
    add_check_constraint :users, "role = 'super_admin' OR company_id IS NOT NULL", name: "users_company_required"
    add_check_constraint :users, "role NOT IN ('manager', 'attendant') OR station_id IS NOT NULL", name: "users_station_required"
  end
end
