FactoryBot.define do
  factory :stock_movement do
    tank
    company { tank.company }
    kind { "purchase" }
    quantity_litres { 100 }
    balance_after_litres { 100 }
    occurred_at { Time.current }
  end
end
