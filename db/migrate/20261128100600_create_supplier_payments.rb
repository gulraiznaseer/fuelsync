class CreateSupplierPayments < ActiveRecord::Migration[8.1]
  def change
    create_table :supplier_payments do |t|
      t.references :company, null: false, foreign_key: true
      t.references :supplier, null: false, foreign_key: true
      t.references :recorded_by, null: false, foreign_key: { to_table: :users }
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.date :paid_on, null: false
      t.string :bank_reference
      t.text :notes

      t.timestamps
    end
    add_index :supplier_payments, :paid_on
    add_check_constraint :supplier_payments, "amount > 0", name: "supplier_payments_amount_positive"
  end
end
