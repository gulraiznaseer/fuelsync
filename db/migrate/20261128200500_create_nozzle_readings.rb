class CreateNozzleReadings < ActiveRecord::Migration[8.1]
  def change
    create_table :nozzle_readings do |t|
      t.uuid :client_uuid, null: false, default: -> { "gen_random_uuid()" }
      t.references :company, null: false, foreign_key: true
      t.references :shift, null: false, foreign_key: true
      t.references :nozzle, null: false, foreign_key: true
      t.decimal :opening_meter, precision: 14, scale: 2, null: false
      t.decimal :closing_meter, precision: 14, scale: 2
      # Price snapshot for this nozzle's fuel on the shift's price date.
      t.decimal :rate_per_litre, precision: 10, scale: 2, null: false

      t.timestamps
    end
    add_index :nozzle_readings, :client_uuid, unique: true
    add_index :nozzle_readings, [ :shift_id, :nozzle_id ], unique: true
    # A nozzle can be in only one open shift at a time.
    add_index :nozzle_readings, :nozzle_id, unique: true, where: "closing_meter IS NULL", name: "index_nozzle_readings_one_open_per_nozzle"
    add_check_constraint :nozzle_readings, "opening_meter >= 0", name: "nozzle_readings_opening_not_negative"
    add_check_constraint :nozzle_readings, "closing_meter IS NULL OR closing_meter >= opening_meter", name: "nozzle_readings_closing_gte_opening"
  end
end
