FactoryBot.define do
  factory :company do
    sequence(:name) { |n| "Company #{n}" }
    phone { "0300-1234567" }
    max_stations { 5 }
    active { true }

    trait(:inactive) { active { false } }
  end
end
