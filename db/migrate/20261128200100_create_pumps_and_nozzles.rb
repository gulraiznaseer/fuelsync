class CreatePumpsAndNozzles < ActiveRecord::Migration[8.1]
  def change
    create_table :pumps do |t|
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.string :label, null: false
      t.string :status, null: false, default: "active"

      t.timestamps
    end
    add_index :pumps, "station_id, lower(label)", unique: true, name: "index_pumps_on_station_and_lower_label"
    add_check_constraint :pumps, "status IN ('active', 'inactive')", name: "pumps_status_valid"

    create_table :nozzles do |t|
      t.references :company, null: false, foreign_key: true
      t.references :pump, null: false, foreign_key: true
      t.references :tank, null: false, foreign_key: true
      t.string :label, null: false
      # Meter reading when the nozzle was added; used as opening meter for its first shift.
      t.decimal :initial_meter, precision: 14, scale: 2, null: false, default: 0
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :nozzles, "pump_id, lower(label)", unique: true, name: "index_nozzles_on_pump_and_lower_label"
    add_check_constraint :nozzles, "initial_meter >= 0", name: "nozzles_initial_meter_not_negative"
  end
end
