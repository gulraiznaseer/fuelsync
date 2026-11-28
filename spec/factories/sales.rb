FactoryBot.define do
  factory :sale do
    transient { reading { association :nozzle_reading } }

    shift { reading.shift }
    nozzle { reading.nozzle }
    created_by { shift.user }
    payment_method { "credit" }
    customer { association :customer, station: shift.station }
    litres { 10 }
    rate_per_litre { reading.rate_per_litre }
    amount { (litres.to_d * rate_per_litre.to_d).round(2) }
    occurred_at { Time.current }

    trait :card do
      payment_method { "card" }
      customer { nil }
      card_machine { association :card_machine, station: shift.station }
      sequence(:invoice_number) { |n| "INV#{n}" }
      batch_number { "B1" }
    end
  end
end
