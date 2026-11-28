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

ActiveRecord::Schema[8.1].define(version: 2026_11_28_210200) do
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

  create_table "card_machines", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.string "bank_name", null: false
    t.string "terminal_id", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "station_id, lower((terminal_id)::text)", name: "index_card_machines_on_station_and_terminal", unique: true
    t.index ["company_id"], name: "index_card_machines_on_company_id"
    t.index ["station_id"], name: "index_card_machines_on_station_id"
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

  create_table "customers", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.string "name", null: false
    t.string "phone"
    t.string "address"
    t.string "system_kind"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "station_id, lower((name)::text)", name: "index_customers_on_station_and_lower_name", unique: true
    t.index ["company_id"], name: "index_customers_on_company_id"
    t.index ["station_id", "system_kind"], name: "index_customers_on_station_id_and_system_kind", unique: true, where: "(system_kind IS NOT NULL)"
    t.index ["station_id"], name: "index_customers_on_station_id"
    t.check_constraint "system_kind IS NULL OR system_kind::text = 'tank_return'::text", name: "customers_system_kind_valid"
  end

  create_table "expense_categories", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.string "name", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "company_id, lower((name)::text)", name: "index_expense_categories_on_company_and_lower_name", unique: true
    t.index ["company_id"], name: "index_expense_categories_on_company_id"
  end

  create_table "expenses", force: :cascade do |t|
    t.uuid "client_uuid", default: -> { "gen_random_uuid()" }, null: false
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.bigint "expense_category_id", null: false
    t.bigint "shift_id"
    t.bigint "recorded_by_id", null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.date "spent_on", null: false
    t.string "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_uuid"], name: "index_expenses_on_client_uuid", unique: true
    t.index ["company_id"], name: "index_expenses_on_company_id"
    t.index ["expense_category_id"], name: "index_expenses_on_expense_category_id"
    t.index ["recorded_by_id"], name: "index_expenses_on_recorded_by_id"
    t.index ["shift_id"], name: "index_expenses_on_shift_id"
    t.index ["spent_on"], name: "index_expenses_on_spent_on"
    t.index ["station_id"], name: "index_expenses_on_station_id"
    t.check_constraint "amount > 0::numeric", name: "expenses_amount_positive"
  end

  create_table "fuel_prices", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.bigint "fuel_type_id", null: false
    t.bigint "created_by_id", null: false
    t.decimal "price_per_litre", precision: 10, scale: 2, null: false
    t.date "effective_from", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_fuel_prices_on_company_id"
    t.index ["created_by_id"], name: "index_fuel_prices_on_created_by_id"
    t.index ["effective_from"], name: "index_fuel_prices_on_effective_from"
    t.index ["fuel_type_id"], name: "index_fuel_prices_on_fuel_type_id"
    t.index ["station_id", "fuel_type_id", "effective_from"], name: "index_fuel_prices_unique_per_day", unique: true
    t.index ["station_id"], name: "index_fuel_prices_on_station_id"
    t.check_constraint "price_per_litre > 0::numeric", name: "fuel_prices_price_positive"
  end

  create_table "fuel_purchases", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.bigint "tank_id", null: false
    t.bigint "supplier_id", null: false
    t.bigint "created_by_id", null: false
    t.string "invoice_number"
    t.decimal "invoice_litres", precision: 12, scale: 2, null: false
    t.decimal "received_litres", precision: 12, scale: 2, null: false
    t.decimal "rate_per_litre", precision: 10, scale: 2, null: false
    t.decimal "total_amount", precision: 14, scale: 2, null: false
    t.decimal "freight_amount", precision: 14, scale: 2
    t.date "purchased_on", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_fuel_purchases_on_company_id"
    t.index ["created_by_id"], name: "index_fuel_purchases_on_created_by_id"
    t.index ["purchased_on"], name: "index_fuel_purchases_on_purchased_on"
    t.index ["station_id", "invoice_number"], name: "index_fuel_purchases_on_station_id_and_invoice_number", unique: true, where: "(invoice_number IS NOT NULL)"
    t.index ["station_id"], name: "index_fuel_purchases_on_station_id"
    t.index ["supplier_id"], name: "index_fuel_purchases_on_supplier_id"
    t.index ["tank_id"], name: "index_fuel_purchases_on_tank_id"
    t.check_constraint "freight_amount IS NULL OR freight_amount >= 0::numeric", name: "fuel_purchases_freight_not_negative"
    t.check_constraint "invoice_litres > 0::numeric", name: "fuel_purchases_invoice_litres_positive"
    t.check_constraint "rate_per_litre > 0::numeric", name: "fuel_purchases_rate_positive"
    t.check_constraint "received_litres > 0::numeric", name: "fuel_purchases_received_litres_positive"
    t.check_constraint "total_amount >= 0::numeric", name: "fuel_purchases_total_not_negative"
  end

  create_table "fuel_types", force: :cascade do |t|
    t.string "name", null: false
    t.string "unit", default: "litre", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_fuel_types_on_lower_name", unique: true
  end

  create_table "month_closings", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.bigint "closed_by_id", null: false
    t.date "month", null: false
    t.datetime "closed_at", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["closed_by_id"], name: "index_month_closings_on_closed_by_id"
    t.index ["company_id"], name: "index_month_closings_on_company_id"
    t.index ["month"], name: "index_month_closings_on_month"
    t.index ["station_id", "month"], name: "index_month_closings_on_station_id_and_month", unique: true
    t.index ["station_id"], name: "index_month_closings_on_station_id"
    t.check_constraint "month = date_trunc('month'::text, month::timestamp with time zone)::date", name: "month_closings_first_of_month"
  end

  create_table "nozzle_readings", force: :cascade do |t|
    t.uuid "client_uuid", default: -> { "gen_random_uuid()" }, null: false
    t.bigint "company_id", null: false
    t.bigint "shift_id", null: false
    t.bigint "nozzle_id", null: false
    t.decimal "opening_meter", precision: 14, scale: 2, null: false
    t.decimal "closing_meter", precision: 14, scale: 2
    t.decimal "rate_per_litre", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_uuid"], name: "index_nozzle_readings_on_client_uuid", unique: true
    t.index ["company_id"], name: "index_nozzle_readings_on_company_id"
    t.index ["nozzle_id"], name: "index_nozzle_readings_on_nozzle_id"
    t.index ["nozzle_id"], name: "index_nozzle_readings_one_open_per_nozzle", unique: true, where: "(closing_meter IS NULL)"
    t.index ["shift_id", "nozzle_id"], name: "index_nozzle_readings_on_shift_id_and_nozzle_id", unique: true
    t.index ["shift_id"], name: "index_nozzle_readings_on_shift_id"
    t.check_constraint "closing_meter IS NULL OR closing_meter >= opening_meter", name: "nozzle_readings_closing_gte_opening"
    t.check_constraint "opening_meter >= 0::numeric", name: "nozzle_readings_opening_not_negative"
  end

  create_table "nozzles", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.bigint "tank_id", null: false
    t.string "label", null: false
    t.decimal "initial_meter", precision: 14, scale: 2, default: "0.0", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "station_id, lower((label)::text)", name: "index_nozzles_on_station_and_lower_label", unique: true
    t.index ["company_id"], name: "index_nozzles_on_company_id"
    t.index ["station_id"], name: "index_nozzles_on_station_id"
    t.index ["tank_id"], name: "index_nozzles_on_tank_id"
    t.check_constraint "initial_meter >= 0::numeric", name: "nozzles_initial_meter_not_negative"
  end

  create_table "payments", force: :cascade do |t|
    t.uuid "client_uuid", default: -> { "gen_random_uuid()" }, null: false
    t.bigint "company_id", null: false
    t.bigint "customer_id", null: false
    t.bigint "received_by_id", null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.date "paid_on", null: false
    t.string "payment_method", null: false
    t.string "reference"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["client_uuid"], name: "index_payments_on_client_uuid", unique: true
    t.index ["company_id"], name: "index_payments_on_company_id"
    t.index ["customer_id"], name: "index_payments_on_customer_id"
    t.index ["paid_on"], name: "index_payments_on_paid_on"
    t.index ["received_by_id"], name: "index_payments_on_received_by_id"
    t.check_constraint "amount > 0::numeric", name: "payments_amount_positive"
    t.check_constraint "payment_method::text = ANY (ARRAY['cash'::character varying, 'bank_transfer'::character varying, 'cheque'::character varying, 'online'::character varying]::text[])", name: "payments_method_valid"
  end

  create_table "sales", force: :cascade do |t|
    t.uuid "client_uuid", default: -> { "gen_random_uuid()" }, null: false
    t.bigint "company_id", null: false
    t.bigint "shift_id", null: false
    t.bigint "nozzle_id", null: false
    t.bigint "customer_id"
    t.bigint "card_machine_id"
    t.bigint "created_by_id", null: false
    t.string "payment_method", null: false
    t.decimal "litres", precision: 12, scale: 2, null: false
    t.decimal "rate_per_litre", precision: 10, scale: 2, null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.string "vehicle_number"
    t.string "invoice_number"
    t.string "batch_number"
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["card_machine_id", "batch_number", "invoice_number"], name: "index_sales_unique_card_slip", unique: true, where: "((payment_method)::text = 'card'::text)"
    t.index ["card_machine_id"], name: "index_sales_on_card_machine_id"
    t.index ["client_uuid"], name: "index_sales_on_client_uuid", unique: true
    t.index ["company_id"], name: "index_sales_on_company_id"
    t.index ["created_by_id"], name: "index_sales_on_created_by_id"
    t.index ["customer_id"], name: "index_sales_on_customer_id"
    t.index ["nozzle_id"], name: "index_sales_on_nozzle_id"
    t.index ["occurred_at"], name: "index_sales_on_occurred_at"
    t.index ["payment_method"], name: "index_sales_on_payment_method"
    t.index ["shift_id"], name: "index_sales_on_shift_id"
    t.check_constraint "litres > 0::numeric AND rate_per_litre > 0::numeric AND amount > 0::numeric", name: "sales_positive_values"
    t.check_constraint "payment_method::text <> 'card'::text OR card_machine_id IS NOT NULL AND invoice_number IS NOT NULL AND batch_number IS NOT NULL", name: "sales_card_needs_slip"
    t.check_constraint "payment_method::text <> 'credit'::text OR customer_id IS NOT NULL", name: "sales_credit_needs_customer"
    t.check_constraint "payment_method::text = ANY (ARRAY['credit'::character varying, 'card'::character varying]::text[])", name: "sales_payment_method_valid"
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

  create_table "shifts", force: :cascade do |t|
    t.uuid "client_uuid", default: -> { "gen_random_uuid()" }, null: false
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.bigint "user_id", null: false
    t.bigint "opened_by_id", null: false
    t.bigint "closed_by_id"
    t.datetime "started_at", null: false
    t.datetime "ended_at"
    t.date "price_date", null: false
    t.decimal "meter_litres", precision: 12, scale: 2
    t.decimal "meter_amount", precision: 14, scale: 2
    t.decimal "credit_amount", precision: 14, scale: 2
    t.decimal "card_amount", precision: 14, scale: 2
    t.decimal "expected_cash", precision: 14, scale: 2
    t.decimal "cash_submitted", precision: 14, scale: 2
    t.decimal "cash_difference", precision: 14, scale: 2
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "expense_amount", precision: 14, scale: 2
    t.index ["client_uuid"], name: "index_shifts_on_client_uuid", unique: true
    t.index ["closed_by_id"], name: "index_shifts_on_closed_by_id"
    t.index ["company_id"], name: "index_shifts_on_company_id"
    t.index ["ended_at"], name: "index_shifts_on_ended_at"
    t.index ["opened_by_id"], name: "index_shifts_on_opened_by_id"
    t.index ["started_at"], name: "index_shifts_on_started_at"
    t.index ["station_id"], name: "index_shifts_on_station_id"
    t.index ["user_id"], name: "index_shifts_on_user_id"
    t.index ["user_id"], name: "index_shifts_one_open_per_user", unique: true, where: "(ended_at IS NULL)"
    t.check_constraint "ended_at IS NULL OR cash_submitted IS NOT NULL", name: "shifts_closed_has_cash"
    t.check_constraint "ended_at IS NULL OR ended_at >= started_at", name: "shifts_end_after_start"
  end

  create_table "staff_dues", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.bigint "user_id", null: false
    t.bigint "shift_id"
    t.bigint "settled_by_id"
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.string "note"
    t.string "status", default: "open", null: false
    t.date "settled_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_staff_dues_on_company_id"
    t.index ["settled_by_id"], name: "index_staff_dues_on_settled_by_id"
    t.index ["settled_on"], name: "index_staff_dues_on_settled_on"
    t.index ["shift_id"], name: "index_staff_dues_on_shift_id"
    t.index ["station_id"], name: "index_staff_dues_on_station_id"
    t.index ["status"], name: "index_staff_dues_on_status"
    t.index ["user_id"], name: "index_staff_dues_on_user_id"
    t.check_constraint "amount > 0::numeric", name: "staff_dues_amount_positive"
    t.check_constraint "status::text = 'open'::text OR settled_on IS NOT NULL", name: "staff_dues_settled_has_date"
    t.check_constraint "status::text = ANY (ARRAY['open'::character varying, 'deducted'::character varying, 'paid'::character varying]::text[])", name: "staff_dues_status_valid"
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

  create_table "stock_movements", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "tank_id", null: false
    t.bigint "created_by_id"
    t.string "source_type"
    t.bigint "source_id"
    t.string "kind", null: false
    t.decimal "quantity_litres", precision: 12, scale: 2, null: false
    t.decimal "balance_after_litres", precision: 12, scale: 2, null: false
    t.datetime "occurred_at", null: false
    t.string "note"
    t.datetime "created_at", null: false
    t.decimal "unit_cost", precision: 12, scale: 4
    t.index ["company_id"], name: "index_stock_movements_on_company_id"
    t.index ["created_by_id"], name: "index_stock_movements_on_created_by_id"
    t.index ["kind"], name: "index_stock_movements_on_kind"
    t.index ["occurred_at"], name: "index_stock_movements_on_occurred_at"
    t.index ["source_type", "source_id"], name: "index_stock_movements_on_source"
    t.index ["tank_id", "occurred_at"], name: "index_stock_movements_on_tank_id_and_occurred_at"
    t.index ["tank_id"], name: "index_stock_movements_on_tank_id"
    t.check_constraint "balance_after_litres >= 0::numeric", name: "stock_movements_balance_not_negative"
    t.check_constraint "kind::text = ANY (ARRAY['opening'::character varying, 'purchase'::character varying, 'sale'::character varying, 'dip_adjustment'::character varying, 'tank_return'::character varying, 'correction'::character varying]::text[])", name: "stock_movements_kind_valid"
    t.check_constraint "unit_cost IS NULL OR unit_cost >= 0::numeric", name: "stock_movements_unit_cost_not_negative"
  end

  create_table "supplier_payments", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "supplier_id", null: false
    t.bigint "recorded_by_id", null: false
    t.decimal "amount", precision: 14, scale: 2, null: false
    t.date "paid_on", null: false
    t.string "bank_reference"
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_supplier_payments_on_company_id"
    t.index ["paid_on"], name: "index_supplier_payments_on_paid_on"
    t.index ["recorded_by_id"], name: "index_supplier_payments_on_recorded_by_id"
    t.index ["supplier_id"], name: "index_supplier_payments_on_supplier_id"
    t.check_constraint "amount > 0::numeric", name: "supplier_payments_amount_positive"
  end

  create_table "suppliers", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.string "name", null: false
    t.string "phone"
    t.string "address"
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "company_id, lower((name)::text)", name: "index_suppliers_on_company_and_lower_name", unique: true
    t.index ["company_id"], name: "index_suppliers_on_company_id"
  end

  create_table "tank_readings", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "tank_id", null: false
    t.bigint "recorded_by_id", null: false
    t.decimal "dip_litres", precision: 12, scale: 2, null: false
    t.decimal "book_litres", precision: 12, scale: 2, null: false
    t.virtual "variance_litres", type: :decimal, precision: 12, scale: 2, as: "(dip_litres - book_litres)", stored: true
    t.datetime "read_at", null: false
    t.text "notes"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["company_id"], name: "index_tank_readings_on_company_id"
    t.index ["read_at"], name: "index_tank_readings_on_read_at"
    t.index ["recorded_by_id"], name: "index_tank_readings_on_recorded_by_id"
    t.index ["tank_id"], name: "index_tank_readings_on_tank_id"
    t.check_constraint "book_litres >= 0::numeric", name: "tank_readings_book_not_negative"
    t.check_constraint "dip_litres >= 0::numeric", name: "tank_readings_dip_not_negative"
  end

  create_table "tanks", force: :cascade do |t|
    t.bigint "company_id", null: false
    t.bigint "station_id", null: false
    t.bigint "fuel_type_id", null: false
    t.string "label", null: false
    t.decimal "capacity_litres", precision: 12, scale: 2, null: false
    t.decimal "current_stock_litres", precision: 12, scale: 2, default: "0.0", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "station_id, lower((label)::text)", name: "index_tanks_on_station_and_lower_label", unique: true
    t.index ["company_id"], name: "index_tanks_on_company_id"
    t.index ["fuel_type_id"], name: "index_tanks_on_fuel_type_id"
    t.index ["station_id"], name: "index_tanks_on_station_id"
    t.check_constraint "capacity_litres > 0::numeric", name: "tanks_capacity_positive"
    t.check_constraint "current_stock_litres <= capacity_litres", name: "tanks_stock_within_capacity"
    t.check_constraint "current_stock_litres >= 0::numeric", name: "tanks_stock_not_negative"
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

  add_foreign_key "card_machines", "companies"
  add_foreign_key "card_machines", "stations"
  add_foreign_key "customers", "companies"
  add_foreign_key "customers", "stations"
  add_foreign_key "expense_categories", "companies"
  add_foreign_key "expenses", "companies"
  add_foreign_key "expenses", "expense_categories"
  add_foreign_key "expenses", "shifts"
  add_foreign_key "expenses", "stations"
  add_foreign_key "expenses", "users", column: "recorded_by_id"
  add_foreign_key "fuel_prices", "companies"
  add_foreign_key "fuel_prices", "fuel_types"
  add_foreign_key "fuel_prices", "stations"
  add_foreign_key "fuel_prices", "users", column: "created_by_id"
  add_foreign_key "fuel_purchases", "companies"
  add_foreign_key "fuel_purchases", "stations"
  add_foreign_key "fuel_purchases", "suppliers"
  add_foreign_key "fuel_purchases", "tanks"
  add_foreign_key "fuel_purchases", "users", column: "created_by_id"
  add_foreign_key "month_closings", "companies"
  add_foreign_key "month_closings", "stations"
  add_foreign_key "month_closings", "users", column: "closed_by_id"
  add_foreign_key "nozzle_readings", "companies"
  add_foreign_key "nozzle_readings", "nozzles"
  add_foreign_key "nozzle_readings", "shifts"
  add_foreign_key "nozzles", "companies"
  add_foreign_key "nozzles", "stations"
  add_foreign_key "nozzles", "tanks"
  add_foreign_key "payments", "companies"
  add_foreign_key "payments", "customers"
  add_foreign_key "payments", "users", column: "received_by_id"
  add_foreign_key "sales", "card_machines"
  add_foreign_key "sales", "companies"
  add_foreign_key "sales", "customers"
  add_foreign_key "sales", "nozzles"
  add_foreign_key "sales", "shifts"
  add_foreign_key "sales", "users", column: "created_by_id"
  add_foreign_key "sessions", "users"
  add_foreign_key "settings", "companies"
  add_foreign_key "shifts", "companies"
  add_foreign_key "shifts", "stations"
  add_foreign_key "shifts", "users"
  add_foreign_key "shifts", "users", column: "closed_by_id"
  add_foreign_key "shifts", "users", column: "opened_by_id"
  add_foreign_key "staff_dues", "companies"
  add_foreign_key "staff_dues", "shifts"
  add_foreign_key "staff_dues", "stations"
  add_foreign_key "staff_dues", "users"
  add_foreign_key "staff_dues", "users", column: "settled_by_id"
  add_foreign_key "stations", "companies"
  add_foreign_key "stock_movements", "companies"
  add_foreign_key "stock_movements", "tanks"
  add_foreign_key "stock_movements", "users", column: "created_by_id"
  add_foreign_key "supplier_payments", "companies"
  add_foreign_key "supplier_payments", "suppliers"
  add_foreign_key "supplier_payments", "users", column: "recorded_by_id"
  add_foreign_key "suppliers", "companies"
  add_foreign_key "tank_readings", "companies"
  add_foreign_key "tank_readings", "tanks"
  add_foreign_key "tank_readings", "users", column: "recorded_by_id"
  add_foreign_key "tanks", "companies"
  add_foreign_key "tanks", "fuel_types"
  add_foreign_key "tanks", "stations"
  add_foreign_key "users", "companies"
  add_foreign_key "users", "stations"
end
