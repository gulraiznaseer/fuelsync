class CreateExpenses < ActiveRecord::Migration[8.1]
  def change
    create_table :expense_categories do |t|
      t.references :company, null: false, foreign_key: true
      t.string :name, null: false
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :expense_categories, "company_id, lower(name)", unique: true, name: "index_expense_categories_on_company_and_lower_name"

    create_table :expenses do |t|
      t.uuid :client_uuid, null: false, default: -> { "gen_random_uuid()" }
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.references :expense_category, null: false, foreign_key: true
      # Set when paid from an attendant's shift cash; reduces that shift's expected cash.
      t.references :shift, foreign_key: true
      t.references :recorded_by, null: false, foreign_key: { to_table: :users }
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.date :spent_on, null: false
      t.string :description

      t.timestamps
    end
    add_index :expenses, :client_uuid, unique: true
    add_index :expenses, :spent_on
    add_check_constraint :expenses, "amount > 0", name: "expenses_amount_positive"

    add_column :shifts, :expense_amount, :decimal, precision: 14, scale: 2
  end
end
