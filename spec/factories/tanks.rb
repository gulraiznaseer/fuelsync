FactoryBot.define do
  factory :tank do
    station
    fuel_type
    sequence(:label) { |n| "Tank #{n}" }
    capacity_litres { 20_000 }
    current_stock_litres { 0 }
    active { true }

    trait(:inactive) { active { false } }

    # Sets stock directly (bypasses the ledger) — for specs that need a starting level.
    transient { stock { nil } }
    after(:create) { |tank, ctx| tank.update_column(:current_stock_litres, ctx.stock) if ctx.stock }
  end
end
