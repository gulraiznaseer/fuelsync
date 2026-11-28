FactoryBot.define do
  factory :nozzle_reading do
    shift
    nozzle { association :nozzle, pump: association(:pump, station: shift.station) }
    opening_meter { 1_000 }
    rate_per_litre { 265.50 }
  end
end
