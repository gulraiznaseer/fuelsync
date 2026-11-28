class CreateTankReadings < ActiveRecord::Migration[8.1]
  def change
    # A dip. Saving one sets the tank's stock to dip_litres; book_litres is the system stock just before.
    create_table :tank_readings do |t|
      t.references :company, null: false, foreign_key: true
      t.references :tank, null: false, foreign_key: true
      t.references :recorded_by, null: false, foreign_key: { to_table: :users }
      t.decimal :dip_litres, precision: 12, scale: 2, null: false
      t.decimal :book_litres, precision: 12, scale: 2, null: false
      t.virtual :variance_litres, type: :decimal, precision: 12, scale: 2, as: "dip_litres - book_litres", stored: true
      t.datetime :read_at, null: false
      t.text :notes

      t.timestamps
    end
    add_index :tank_readings, :read_at
    add_check_constraint :tank_readings, "dip_litres >= 0", name: "tank_readings_dip_not_negative"
    add_check_constraint :tank_readings, "book_litres >= 0", name: "tank_readings_book_not_negative"
  end
end
