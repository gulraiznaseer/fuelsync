FactoryBot.define do
  factory :station do
    company
    sequence(:name) { |n| "Station #{n}" }
    city { "Lahore" }
    active { true }

    trait(:inactive) { active { false } }
  end
end
