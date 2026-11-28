class CreateFuelPurchases < ActiveRecord::Migration[8.1]
  def change
    create_table :fuel_purchases do |t|
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.references :tank, null: false, foreign_key: true
      t.references :supplier, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.string :invoice_number
      t.decimal :invoice_litres, precision: 12, scale: 2, null: false
      t.decimal :received_litres, precision: 12, scale: 2, null: false
      t.decimal :rate_per_litre, precision: 10, scale: 2, null: false
      t.decimal :total_amount, precision: 14, scale: 2, null: false
      t.decimal :freight_amount, precision: 14, scale: 2
      t.date :purchased_on, null: false
      t.text :notes

      t.timestamps
    end
    add_index :fuel_purchases, :purchased_on
    add_index :fuel_purchases, [ :station_id, :invoice_number ], unique: true, where: "invoice_number IS NOT NULL"
    add_check_constraint :fuel_purchases, "invoice_litres > 0", name: "fuel_purchases_invoice_litres_positive"
    add_check_constraint :fuel_purchases, "received_litres > 0", name: "fuel_purchases_received_litres_positive"
    add_check_constraint :fuel_purchases, "rate_per_litre > 0", name: "fuel_purchases_rate_positive"
    add_check_constraint :fuel_purchases, "total_amount >= 0", name: "fuel_purchases_total_not_negative"
    add_check_constraint :fuel_purchases, "freight_amount IS NULL OR freight_amount >= 0", name: "fuel_purchases_freight_not_negative"
  end
end
