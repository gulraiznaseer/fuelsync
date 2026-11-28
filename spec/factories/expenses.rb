FactoryBot.define do
  factory :expense_category do
    company
    sequence(:name) { |n| "Category #{n}" }
    active { true }
  end

  factory :expense do
    station
    expense_category { association :expense_category, company: station.company }
    recorded_by { association :user, :manager, station: station }
    amount { 1_500 }
    spent_on { Time.zone.today }
    description { "Tea" }
  end

  factory :month_closing do
    station
    closed_by { association :user, :admin, company: station.company }
    month { Time.zone.today.prev_month.beginning_of_month }
    closed_at { Time.current }
  end
end
