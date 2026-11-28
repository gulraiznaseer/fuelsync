FactoryBot.define do
  factory :fuel_purchase do
    tank
    station { tank.station }
    supplier { association :supplier, company: tank.company }
    created_by { association :user, :manager, station: tank.station }
    sequence(:invoice_number) { |n| "INV-#{n}" }
    invoice_litres { 5_000 }
    received_litres { 5_000 }
    rate_per_litre { 265.50 }
    purchased_on { Time.zone.today }

    trait(:with_shortage) { received_litres { 4_950 } }
    trait(:with_freight) { freight_amount { 3_500 } }
  end
end
