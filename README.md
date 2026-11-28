# FuelSync

Multi-company fuel station management (SaaS) — stock, shifts, sales, credit customers and reports.

## Requirements
- Ruby 3.4.13 (see `.ruby-version`)
- PostgreSQL 14+
- Google Chrome (for JavaScript system specs)

## Setup
```sh
bundle install
bin/rails db:setup        # create, migrate, seed
bin/dev                   # Rails server + Tailwind watcher on http://localhost:3000
```

## Tests
```sh
bundle exec rspec                 # all specs (coverage report in coverage/)
bundle exec rspec spec/system     # browser flows only
COVERAGE=false bundle exec rspec  # skip coverage
```

## Roles
| Role | Scope |
|---|---|
| Super admin | Platform owner. Manages companies and their admins. Read-only on company data. |
| Admin | Company owner. Everything in their company. |
| Manager | One station. Manages its attendants (more in later phases). |
| Attendant | One station. Shifts, sales and readings. |

## Demo logins
Added in Phase 5 (seed data).

See `DECISIONS.md` for all confirmed product and technical decisions.
