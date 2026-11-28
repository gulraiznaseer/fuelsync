# FuelSync

Fuel station management for Pakistan (multi-company SaaS): tanks and stock, tanker purchases, dips,
meter-based shifts, credit/card sales, credit customers, supplier dues, staff shortages and reports.

## Requirements
- Ruby 3.4.13 (see `.ruby-version`)
- PostgreSQL 14+
- Google Chrome (only for JavaScript system specs)

## Run locally
```sh
bundle install
bin/rails db:setup        # create, migrate and load demo data
bin/dev                   # Rails + Tailwind watcher → http://localhost:3000
```
Start over with fresh demo data: `bin/rails db:reset`

## Demo logins (password `password123`)
| Role | Email | What to try |
|---|---|---|
| Super admin | super@fuelsync.test | Companies, create a company and its admin, "View company data" (read-only) |
| Admin (owner) | admin@fuelsync.test | Everything in Demo Fuels: setup, edits/deletes, supplier payments, reports |
| Manager | manager@fuelsync.test | Ravi Road station: prices, nozzles, purchases, dips, shifts, customers, reports |
| Attendant | attendant@fuelsync.test | Has an open shift today: record credit/card sales, close the shift |
| Attendant 2 | attendant2@fuelsync.test | No open shift: open one on Nozzles 3–4 |

Demo data: Demo Fuels → Ravi Road (Lahore); Petrol, Hi-Octane, Diesel; 3 tanks (Hi-Octane is low);
4 nozzles; suppliers PSO and Shell; customers Ali Transport and City Taxi Service; HBL card machine;
6 days of closed shifts with credit/card sales, 4 tanker deliveries, a dip, a Petrol price change,
some cash shortages (staff dues) and payments.

## Tests
```sh
bundle exec rspec                 # all specs (coverage report in coverage/)
bundle exec rspec spec/system     # browser flows
COVERAGE=false bundle exec rspec  # skip coverage
```

## Roles
| Role | Scope |
|---|---|
| Super admin | Platform owner. Companies and their admins. Read-only on company data. |
| Admin | Company owner. Everything in the company, incl. edit/delete of saved records. |
| Manager | One station: prices, nozzles, tanks, purchases, dips, shifts, customers, reports. |
| Attendant | One station: opens/closes own shifts, records credit/card sales. |

See `DECISIONS.md` for every confirmed product and technical decision.
