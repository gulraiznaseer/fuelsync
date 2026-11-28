class CreateSales < ActiveRecord::Migration[8.1]
  def change
    # Individually recorded sales (credit and card). Cash is derived from meters at shift close.
    create_table :sales do |t|
      t.uuid :client_uuid, null: false, default: -> { "gen_random_uuid()" }
      t.references :company, null: false, foreign_key: true
      t.references :shift, null: false, foreign_key: true
      t.references :nozzle, null: false, foreign_key: true
      t.references :customer, foreign_key: true
      t.references :card_machine, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.string :payment_method, null: false
      t.decimal :litres, precision: 12, scale: 2, null: false
      t.decimal :rate_per_litre, precision: 10, scale: 2, null: false
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.string :vehicle_number
      t.string :invoice_number
      t.string :batch_number
      t.datetime :occurred_at, null: false

      t.timestamps
    end
    add_index :sales, :client_uuid, unique: true
    add_index :sales, :occurred_at
    add_index :sales, :payment_method
    add_index :sales, [ :card_machine_id, :batch_number, :invoice_number ], unique: true, where: "payment_method = 'card'",
              name: "index_sales_unique_card_slip"
    add_check_constraint :sales, "payment_method IN ('credit', 'card')", name: "sales_payment_method_valid"
    add_check_constraint :sales, "litres > 0 AND rate_per_litre > 0 AND amount > 0", name: "sales_positive_values"
    add_check_constraint :sales, "payment_method <> 'credit' OR customer_id IS NOT NULL", name: "sales_credit_needs_customer"
    add_check_constraint :sales,
      "payment_method <> 'card' OR (card_machine_id IS NOT NULL AND invoice_number IS NOT NULL AND batch_number IS NOT NULL)",
      name: "sales_card_needs_slip"
  end
end
