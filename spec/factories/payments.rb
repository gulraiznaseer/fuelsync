FactoryBot.define do
  factory :payment do
    customer
    received_by { association :user, :manager, station: customer.station }
    amount { 5_000 }
    paid_on { Time.zone.today }
    payment_method { "cash" }
  end
end
