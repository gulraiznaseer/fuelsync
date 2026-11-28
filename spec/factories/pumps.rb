FactoryBot.define do
  factory :pump do
    station
    sequence(:label) { |n| "Pump #{n}" }
    status { "active" }

    trait(:inactive) { status { "inactive" } }
  end
end
