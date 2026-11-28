FactoryBot.define do
  factory :nozzle do
    station
    tank { association :tank, station: station }
    sequence(:label) { |n| "Nozzle #{n}" }
    initial_meter { 1_000 }
    active { true }

    trait(:inactive) { active { false } }
  end
end
