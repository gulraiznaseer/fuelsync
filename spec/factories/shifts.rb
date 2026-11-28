FactoryBot.define do
  factory :shift do
    station
    user { association :user, :attendant, station: station }
    opened_by { user }
    started_at { 2.hours.ago }
    price_date { started_at.to_date }

    trait :closed do
      ended_at { Time.current }
      closed_by { user }
      cash_submitted { 0 }
      meter_litres { 0 }
      meter_amount { 0 }
      credit_amount { 0 }
      card_amount { 0 }
      expected_cash { 0 }
      cash_difference { 0 }
    end
  end
end
