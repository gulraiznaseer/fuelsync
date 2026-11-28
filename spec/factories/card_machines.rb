FactoryBot.define do
  factory :card_machine do
    station
    bank_name { "HBL" }
    sequence(:terminal_id) { |n| "T-#{1000 + n}" }
    active { true }
  end
end
