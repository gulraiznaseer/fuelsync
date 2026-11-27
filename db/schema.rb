# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_11_27_233950) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "audits", force: :cascade do |t|
    t.bigint "auditable_id"
    t.string "auditable_type"
    t.bigint "associated_id"
    t.string "associated_type"
    t.bigint "user_id"
    t.string "user_type"
    t.string "username"
    t.string "action"
    t.jsonb "audited_changes"
    t.integer "version", default: 0
    t.string "comment"
    t.string "remote_address"
    t.string "request_uuid"
    t.datetime "created_at"
    t.index ["associated_type", "associated_id"], name: "associated_index"
    t.index ["auditable_type", "auditable_id", "version"], name: "auditable_index"
    t.index ["created_at"], name: "index_audits_on_created_at"
    t.index ["request_uuid"], name: "index_audits_on_request_uuid"
    t.index ["user_id", "user_type"], name: "user_index"
  end

  create_table "companies", force: :cascade do |t|
    t.string "name", null: false
    t.string "phone"
    t.string "address"
    t.integer "max_stations", default: 1, null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_companies_on_lower_name", unique: true
    t.check_constraint "max_stations >= 1", name: "companies_max_stations_positive"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "settings", force: :cascade do |t|
    t.bigint "company_id"
    t.string "key", null: false
    t.string "value", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id", "key"], name: "index_settings_on_company_id_and_key", unique: true, where: "(company_id IS NOT NULL)"
    t.index ["company_id"], name: "index_settings_on_company_id"
    t.index ["key"], name: "index_settings_on_platform_key", unique: true, where: "(company_id IS NULL)"
  end

  create_table "stations", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.string "name", null: false
    t.string "city", null: false
    t.string "address"
    t.string "phone"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "company_id, lower((name)::text)", name: "index_stations_on_company_and_lower_name", unique: true
    t.index ["company_id"], name: "index_stations_on_company_id"
  end

  create_table "users", force: :cascade do |t|
    t.bigint "company_id"
    t.bigint "station_id"
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "phone"
    t.string "password_digest", null: false
    t.string "role", null: false
    t.boolean "active", default: true, null: false
    t.boolean "can_modify_records", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_users_on_company_id"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.index ["role"], name: "index_users_on_role"
    t.index ["station_id"], name: "index_users_on_station_id"
    t.check_constraint "(role::text <> ALL (ARRAY['manager'::character varying, 'attendant'::character varying]::text[])) OR station_id IS NOT NULL", name: "users_station_required"
    t.check_constraint "role::text = 'super_admin'::text OR company_id IS NOT NULL", name: "users_company_required"
    t.check_constraint "role::text = ANY (ARRAY['super_admin'::character varying, 'admin'::character varying, 'manager'::character varying, 'attendant'::character varying]::text[])", name: "users_role_valid"
  end

  add_foreign_key "sessions", "users"
  add_foreign_key "settings", "companies"
  add_foreign_key "stations", "companies"
  add_foreign_key "users", "companies"
  add_foreign_key "users", "stations"
end
