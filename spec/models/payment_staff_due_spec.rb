require "rails_helper"

RSpec.describe Payment do
  subject { build(:payment) }

  it { is_expected.to belong_to(:customer) }
  it { is_expected.to belong_to(:received_by).class_name("User") }
  it { is_expected.to validate_numericality_of(:amount).is_greater_than(0) }

  it "accepts cash, bank transfer, cheque and online" do
    %w[cash bank_transfer cheque online].each { |m| expect(build(:payment, payment_method: m)).to be_valid }
    expect(build(:payment, payment_method: "card")).not_to be_valid
  end

  it "cannot be recorded for the tank-return customer" do
    expect(build(:payment, customer: create(:customer, :tank_return))).not_to be_valid
  end
end

RSpec.describe StaffDue do
  subject { build(:staff_due) }

  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:shift).optional }
  it { is_expected.to validate_numericality_of(:amount).is_greater_than(0) }

  it "is settled as deducted from salary or paid" do
    due = create(:staff_due)
    manager = create(:user, :manager, station: due.station)
    due.settle!(status: "deducted", by: manager)
    expect(due.reload).to have_attributes(status: "deducted", settled_by: manager, settled_on: Time.zone.today)
  end

  it "rejects other settle statuses" do
    expect { create(:staff_due).settle!(status: "open", by: create(:user, :admin)) }.to raise_error(ArgumentError)
  end
end
