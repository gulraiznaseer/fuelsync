class CreateSettings < ActiveRecord::Migration[8.1]
  def change
    # company_id NULL = platform default (set by super admin); otherwise a company override.
    create_table :settings do |t|
      t.references :company, foreign_key: true
      t.string :key, null: false
      t.string :value, null: false

      t.timestamps
    end
    add_index :settings, [ :company_id, :key ], unique: true, where: "company_id IS NOT NULL"
    add_index :settings, :key, unique: true, where: "company_id IS NULL", name: "index_settings_on_platform_key"
  end
end
