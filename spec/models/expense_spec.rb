require "rails_helper"

RSpec.describe Expense do
  subject { build(:expense) }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to belong_to(:expense_category) }
  it { is_expected.to belong_to(:shift).optional }
  it { is_expected.to belong_to(:recorded_by).class_name("User") }
  it { is_expected.to validate_numericality_of(:amount).is_greater_than(0) }

  it "rejects a future date" do
    expect(build(:expense, spent_on: Date.tomorrow)).not_to be_valid
  end

  it "requires the shift to be at the same station" do
    expect(build(:expense, shift: create(:shift))).not_to be_valid
  end

  it "takes its date from the shift" do
    shift = create(:shift, started_at: 1.day.ago, price_date: 1.day.ago.to_date)
    expense = create(:expense, station: shift.station, shift: shift, spent_on: nil)
    expect(expense.spent_on).to eq(1.day.ago.to_date)
  end

  it "creates default categories for every new company" do
    expect(create(:company).then { |c| ExpenseCategory.where(company: c).pluck(:name) }).to include("Driver tips", "Tea & food", "Salaries & wages")
  end
end
