FactoryBot.define do
  factory :fuel_price do
    station
    fuel_type
    created_by { association :user, :manager, station: station }
    price_per_litre { 265.50 }
    effective_from { Time.zone.today }

    trait(:upcoming) { effective_from { Time.zone.tomorrow } }
  end
end
