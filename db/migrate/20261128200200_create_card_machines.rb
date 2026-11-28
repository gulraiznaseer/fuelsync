class CreateCardMachines < ActiveRecord::Migration[8.1]
  def change
    create_table :card_machines do |t|
      t.references :company, null: false, foreign_key: true
      t.references :station, null: false, foreign_key: true
      t.string :bank_name, null: false
      t.string :terminal_id, null: false
      t.boolean :active, null: false, default: true

      t.timestamps
    end
    add_index :card_machines, "station_id, lower(terminal_id)", unique: true, name: "index_card_machines_on_station_and_terminal"
  end
end
