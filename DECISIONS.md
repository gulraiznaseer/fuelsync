# FuelSync — Decisions

Confirmed decisions. Update this file whenever a new decision is confirmed.

## Product
- Software for fuel stations in Pakistan. Multi-station (admin sees all; manager/attendant see own station).
- **Online-only for v1.** Offline mode (attendant shift screen, sync later) planned for a later phase (~2–3 months).
- Offline groundwork built in now: client-generated UUIDs on sales, shifts, readings, payments; `occurred_at` + `created_at` timestamps; idempotent service objects.

## Stack
- Ruby 3.4.13 (run via `rvm 3.4.13 do`; upgraded from 3.4.12 for CVE-2026-132825), Rails 8.1.4, PostgreSQL.
- Bigint primary keys; single database with `station_id` scoping.
- Decimals only: litres `decimal(12,2)`, money `decimal(14,2)`, price per litre `decimal(10,2)`.
- Validations in models **and** DB check constraints.
- Tailwind via `tailwindcss-rails` (no Node). Importmap + Propshaft kept.
- Hotwire: Turbo Frames/Streams for forms, Stimulus for small interactions. No live broadcasting in v1.
- UI built with partials and helpers (no ViewComponent). Mobile-first. No chart library in v1.

## Auth & permissions
- Rails 8 authentication generator (email + password). No public sign-up; admin/manager create users.
- No password-reset emails; admin resets passwords.
- Authorization: **CanCanCan** (`Ability` class, `accessible_by` for station scoping, `check_authorization` in controllers).
- Roles: `role` enum on users (admin, manager, attendant). No Rolify — 3 fixed roles, one per user.
- Audit trail: **audited** (paper_trail has no Rails 8.1 support), with user = current user.

## Libraries
- Pagination: **Pagy**.
- CSV export: `csv` gem.
- Printable reports: print CSS (no PDF gem in v1).
- Background jobs: Solid Queue (inside Puma).
- Services: `app/services/<area>/<action>.rb`, `.call` returning a `Result` (success?, record, errors).

## Settings
- Secrets and infrastructure in `.env`.
- Business settings (currency, timezone, low-stock %, date format, company name, max stations) in a DB `settings` table, editable by admin.

## Locale
- English UI. Timezone `Asia/Karachi`. Currency "Rs 1,234.50". Dates `dd-mm-yyyy`.

## Testing
- RSpec, FactoryBot, shoulda-matchers, Faker, Capybara, selenium-webdriver, SimpleCov.
- System specs use rack_test by default; `js: true` uses headless Chrome.
- Concurrency specs run outside transactions with real threads.
- Remove `test/`. Update GitHub Actions CI to run RSpec, RuboCop, Brakeman.

## Deployment
- AWS EC2 with **Mina** (`mina`, `mina-puma`), Puma under systemd behind Nginx.
- PostgreSQL on the same EC2 server; move to RDS later only if needed.
- One production database (no separate cache/queue/cable DBs).
- Remove Kamal, Dockerfile, `.kamal/`, Thruster.
- `config/deploy.rb` written with placeholders (server IP, user, path).
- No email (SES) in v1.

## Git
- Baseline commit of the generated app first, then one commit per phase on `feature/fuelsync-v1`. No push unless asked.

## Business rules (round 1)
- Sales by meter: litres sold = closing − opening meter. Only credit and card sales are entered individually. Cash expected = meter amount − credit − card.
- Shift close: attendant enters cash handed over; system shows short/excess.
- Fuel price has an effective **date only** (no time). New prices take effect at midnight, which is also a shift change.
- A shift belongs to one attendant and their assigned nozzles; a nozzle can't be in two open shifts.
- Customers and payments belong to a station.
- **No credit limit.** Customers can take unlimited credit (balance still tracked).
- Suppliers get their own table.
- Prices include tax. No tax or discount calculations in v1.
- Edit/delete: only admin by default. Admin can grant this permission to specific users. Everyone else cannot edit or delete saved records.
- Every create/edit screen shows a review (confirm) modal before saving.
- Shifts normally change at 8am and 8pm (not hard-coded; open/close anytime). On a price-change day, the shift is closed at midnight and a new one opened.
- A shift's sales use the price effective on the shift's **start date**. If a new price starts tomorrow, the app warns to close open shifts at midnight.
- `credit_limit` removed from customers.
- Edit/delete permission is a per-user checkbox ("Can edit/delete records") set by admin.
- Editing or deleting a purchase or sale automatically adjusts tank stock and is logged in the audit trail.

## Business rules (round 2)
- Dips are optional (any day may be skipped). When a dip is entered, tank stock is set to the dip and the variance is recorded as a stock adjustment.
- Purchases record invoice litres and received litres; stock increases by received litres.
- Supplier dues are tracked (what we owe each supplier, and payments to them).
- Opening meter auto-fills from the previous shift's closing; only users with edit permission can change it.
- Test fuel: counted as a sale through the meter, then recorded as a "return to tank" that adds the litres back to stock.
- Payment methods: cash, card, online, bank transfer, cheque. Multiple card machines / accounts supported.
- Card sales record invoice number and batch number; duplicates not allowed.
- Only managers and admins can add customers.
- Cash shortage handling: **to be discussed later**.
- Tank return (test fuel): recorded as a credit sale to a built-in "Tank Return" customer per station (so cash isn't short), and the litres are added back to tank stock.
- Card duplicate rule: invoice number + batch number unique per card machine.
- Supplier payments: sales money goes to the bank; suppliers are paid from the bank (record amount, date, bank reference).
- Accounts/card machines table: **to be discussed later**.

## Multi-tenancy & roles (Phase 1)
- SaaS, sold to multiple fuel companies. Hierarchy: super admin → companies → admin (company owner, all its stations) → stations → managers, attendants.
- Roles: `super_admin`, `admin`, `manager`, `attendant`.
- One shared database; tenant data tagged with `company_id` using **acts_as_tenant**.
- Fuel types are a global list managed by super admin.
- One website for all; login lands the user in their company. Subdomains later.
- No billing in v1. Super admin activates/deactivates companies and sets max stations per company.
- Super admin can view any company's data (support), but cannot edit it.
- Settings: platform defaults by super admin; company admin can override for their company.
- User creation: super admin creates admins; admin creates any user in their company; manager creates attendants for own station only.
- Stations: name, city, address, phone, active flag (no license no).
- Passwords min 8 chars. Admin resets anyone in company; manager resets own attendants.
- Users are deactivated, never deleted.
- Login by email only; phone stored on profile.

## Purchase module (Phase 2)
- Purchase total = invoice litres × rate. Tank stock increases by **received** litres.
- A purchase that would overfill the tank (stock + received > capacity) is blocked.
- Purchase date may be today or in the past, never in the future.
- Dips are entered by managers and admins.
- Suppliers are shared across all stations of a company.
- Supplier balance = purchases − supplier payments.
- Supplier payments (amount, date, bank reference, notes) are recorded by **admins only**.
- Optional freight cost on purchases, not included in the per-litre rate.
- Purchases are recorded by managers and admins.
- Managers can see supplier balances but cannot record supplier payments.
- Stock ledger: every stock change is a `stock_movements` row (opening, purchase, sale, dip_adjustment, tank_return, correction). `tanks.current_stock_litres` is the running total, changed only via `Tank#apply_movement!` on a locked row.
- Dip time = time it is entered (no backdating), so the book figure is exact.
- Tanks can be created with opening stock (posted as an "opening" ledger row). Stock is never edited directly.
- Managers can add suppliers; only admins edit them.

## Sale module (Phase 3)
- **Litres use 2 decimals** everywhere (`decimal(12,2)`), money 2 decimals. (Changed from 3.)
- Stock is reduced **once, at shift close**, by meter litres per nozzle. Credit/card entries only split the money; they never reduce stock.
- Small `card_machines` list per station (bank, terminal ID). Card sale invoice + batch unique per machine. Full accounts design later.
- Attendant opens a shift by picking nozzles; opening meters auto-fill from last closing. Managers can open/close shifts for attendants.
- Credit sale: nozzle, customer, optional vehicle no, litres **or** amount (other is calculated).
- Card sale: nozzle, card machine, amount, invoice no, batch no.
- Fuel prices per station + fuel type with effective date; set by managers and admins.
- Customer payments by managers and admins, outside shifts. Methods: cash, bank transfer, cheque, online.
- Cash **shortage** at close becomes a due against the attendant (with note); manager later marks it deducted from salary or paid in cash.
- Cash **excess**: attendant keeps it; recorded on the shift, no due.
- Printable shift report after closing.
- Nozzles store an `initial_meter` (meter when added) used as the first shift's opening meter. Tank and initial meter are fixed once the nozzle has been used.
- Fuel prices already in effect can't be edited or deleted (shifts used them); only upcoming prices can.
- Recording a sale needs a nozzle from the shift; its rate is the shift's snapshot price for that nozzle.
- Closing a shift is blocked if a tank has less stock than the metered litres (record the missing purchase or a dip first).
- Editing/deleting a sale on a closed shift re-snapshots the shift totals and updates the attendant's shortage due; blocked if that due was already settled.
- Built-in "Tank Return" customer per station; it can't receive payments.
- Shifts, nozzle readings, sales and payments have a `client_uuid` (offline groundwork); forms send one so double-submits create nothing twice.

## Dashboard & reports (Phase 4)
- Dashboard: today's sales by fuel type (litres, amount), tank stock with low-stock warning, open shifts, open staff dues total, customer credit outstanding.
- Admin with many stations: dashboard combines all stations, with a station filter.
- Reports: daily sales (per day + fuel: litres, amount, credit, card, expected cash), stock movement per tank (opening, purchases, sales, tank returns, dip variance, corrections, closing), customer credit balances as of a date, supplier balances as of a date.
- Every report: date filter, CSV export, printable.
- Reports visible to admins and managers (own station). Attendants see only their own open shift on the dashboard.
- A shift's sales count on the **date the shift started** (same date its prices come from). Night shift 8pm–8am counts on the start day. *(Confirm.)*
- Supplier balances report is company-wide (suppliers are shared).

## Changes after Phase 4
- **Pumps removed.** Nozzles belong directly to a station and a tank; nozzle names are unique per station.
- Deployment (Mina, production config) postponed; testing locally for now.

## Month lock, profit, expenses (Phase 5)
- **Month lock** per station, closed by admin only. Once closed, nobody (incl. admin) can add/edit/delete purchases, dips, shifts, sales, payments or expenses dated in that month. Admin can reopen with a reason (logged). A month can't be closed while it has open shifts, or before it has ended. Supplier payments (company-wide) lock when every active station has closed that month.
- **Cost method: moving weighted average** per tank, recalculated after every delivery. Purchase cost per received litre = (invoice litres × rate + freight) ÷ received litres. Opening stock needs a cost per litre. Dip gains/losses and tank returns are valued at the tank's current average cost. Calculated by replaying the stock ledger, so edits are always reflected.
- **Profit report**: revenue (meter amount, minus tank returns) − cost of fuel sold = gross profit; minus dip stock loss/gain; minus expenses = **net profit**. Per station and fuel, any date range, CSV + print. No dealer-margin estimate.
- **Expenses**: editable categories per company (defaults: Driver tips, Shipping, Electricity, Solar, Salaries & wages, Tea & food, Repairs, Other). Fields: station, category, amount, date, description (no receipt photos in v1).
- Expenses **paid from shift cash** are linked to the shift and reduce its expected cash. Attendants may record only these; managers/admins record any expense.
- Freight on purchases is part of fuel cost — not entered again as an expense.
- Expense edits follow the same permission and month-lock rules. Expense report by category and day, CSV + print.
