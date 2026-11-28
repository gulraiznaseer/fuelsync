class CreateStaffDues < ActiveRecord::Migration[8.1]
  def change
    # Cash shortages owed by an attendant (deducted from salary or paid back).
    create_table :staff_dues do |t|
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.references :shift, foreign_key: true
      t.references :settled_by, foreign_key: { to_table: :users }
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.string :note
      t.string :status, null: false, default: "open"
      t.date :settled_on

      t.timestamps
    end
    add_index :staff_dues, :status
    add_index :staff_dues, :settled_on
    add_check_constraint :staff_dues, "amount > 0", name: "staff_dues_amount_positive"
    add_check_constraint :staff_dues, "status IN ('open', 'deducted', 'paid')", name: "staff_dues_status_valid"
    add_check_constraint :staff_dues, "status = 'open' OR settled_on IS NOT NULL", name: "staff_dues_settled_has_date"
  end
end
