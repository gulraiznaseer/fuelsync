class CreateShifts < ActiveRecord::Migration[8.1]
  def change
    create_table :shifts do |t|
      t.uuid :client_uuid, null: false, default: -> { "gen_random_uuid()" }
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :opened_by, null: false, foreign_key: { to_table: :users }
      t.references :closed_by, foreign_key: { to_table: :users }
      t.datetime :started_at, null: false
      t.datetime :ended_at
      # Prices for the whole shift come from this date (the start date).
      t.date :price_date, null: false
      # Snapshot of the reconciliation, filled at close.
      t.decimal :meter_litres, precision: 12, scale: 2
      t.decimal :meter_amount, precision: 14, scale: 2
      t.decimal :credit_amount, precision: 14, scale: 2
      t.decimal :card_amount, precision: 14, scale: 2
      t.decimal :expected_cash, precision: 14, scale: 2
      t.decimal :cash_submitted, precision: 14, scale: 2
      t.decimal :cash_difference, precision: 14, scale: 2
      t.text :notes

      t.timestamps
    end
    add_index :shifts, :client_uuid, unique: true
    add_index :shifts, :started_at
    add_index :shifts, :ended_at
    add_index :shifts, :user_id, unique: true, where: "ended_at IS NULL", name: "index_shifts_one_open_per_user"
    add_check_constraint :shifts, "ended_at IS NULL OR ended_at >= started_at", name: "shifts_end_after_start"
    add_check_constraint :shifts, "ended_at IS NULL OR cash_submitted IS NOT NULL", name: "shifts_closed_has_cash"
  end
end
