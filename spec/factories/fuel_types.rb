FactoryBot.define do
  factory :fuel_type do
    sequence(:name) { |n| "Fuel #{n}" }
    unit { "litre" }
    active { true }

    trait(:inactive) { active { false } }
  end
end
