class CreatePayments < ActiveRecord::Migration[8.1]
  def change
    # Money received from credit customers.
    create_table :payments do |t|
      t.uuid :client_uuid, null: false, default: -> { "gen_random_uuid()" }
      t.references :company, null: false, foreign_key: true
      t.references :customer, null: false, foreign_key: true
      t.references :received_by, null: false, foreign_key: { to_table: :users }
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.date :paid_on, null: false
      t.string :payment_method, null: false
      t.string :reference
      t.text :notes

      t.timestamps
    end
    add_index :payments, :client_uuid, unique: true
    add_index :payments, :paid_on
    add_check_constraint :payments, "amount > 0", name: "payments_amount_positive"
    add_check_constraint :payments, "payment_method IN ('cash', 'bank_transfer', 'cheque', 'online')", name: "payments_method_valid"
  end
end
