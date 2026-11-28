FactoryBot.define do
  factory :staff_due do
    station
    user { association :user, :attendant, station: station }
    amount { 500 }
    note { "Cash short" }
    status { "open" }

    trait(:deducted) { status { "deducted" } && settled_on { Time.zone.today } }
  end
end
