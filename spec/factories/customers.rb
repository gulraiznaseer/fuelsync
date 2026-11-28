FactoryBot.define do
  factory :customer do
    station
    sequence(:name) { |n| "Customer #{n}" }
    phone { "0300-7654321" }
    active { true }

    trait :tank_return do
      name { "Tank Return" }
      system_kind { "tank_return" }
    end
  end
end
