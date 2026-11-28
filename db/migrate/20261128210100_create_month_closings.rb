class CreateMonthClosings < ActiveRecord::Migration[8.1]
  def change
    # A row means the month is closed (locked) for that station. Reopening deletes the row (audited with a reason).
    create_table :month_closings do |t|
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.references :closed_by, null: false, foreign_key: { to_table: :users }
      t.date :month, null: false
      t.datetime :closed_at, null: false
      t.text :notes

      t.timestamps
    end
    add_index :month_closings, [ :station_id, :month ], unique: true
    add_index :month_closings, :month
    add_check_constraint :month_closings, "month = date_trunc('month', month)::date", name: "month_closings_first_of_month"
  end
end
