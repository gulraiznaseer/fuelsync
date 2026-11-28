FactoryBot.define do
  factory :supplier do
    company
    sequence(:name) { |n| "Supplier #{n}" }
    phone { "042-1234567" }
    active { true }

    trait(:inactive) { active { false } }
  end
end
