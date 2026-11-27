FactoryBot.define do
  factory :setting do
    company { nil }
    key { "low_stock_percent" }
    value { "20" }
  end
end
