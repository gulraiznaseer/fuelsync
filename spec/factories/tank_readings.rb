FactoryBot.define do
  factory :tank_reading do
    tank
    recorded_by { association :user, :manager, station: tank.station }
    dip_litres { 1_000 }
    book_litres { 1_000 }
    read_at { Time.current }
  end
end
