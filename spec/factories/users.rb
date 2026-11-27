FactoryBot.define do
  factory :user do
    sequence(:name) { |n| "User #{n}" }
    sequence(:email_address) { |n| "user#{n}@example.com" }
    password { "password123" }
    role { "attendant" }
    station
    company { station&.company }

    trait :super_admin do
      role { "super_admin" }
      station { nil }
      company { nil }
    end

    trait :admin do
      role { "admin" }
      station { nil }
      company
    end

    trait :manager do
      role { "manager" }
    end

    trait :attendant do
      role { "attendant" }
    end

    trait(:inactive) { active { false } }
    trait(:can_modify) { can_modify_records { true } }
  end
end
