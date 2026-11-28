FactoryBot.define do
  factory :nozzle do
    pump
    tank { association :tank, station: pump.station }
    sequence(:label) { |n| "Nozzle #{n}" }
    initial_meter { 1_000 }
    active { true }

    trait(:inactive) { active { false } }
  end
end
