require "rails_helper"

RSpec.describe SupplierPayment do
  subject { build(:supplier_payment) }

  it { is_expected.to belong_to(:supplier) }
  it { is_expected.to belong_to(:recorded_by).class_name("User") }
  it { is_expected.to validate_numericality_of(:amount).is_greater_than(0) }
  it { is_expected.to validate_presence_of(:paid_on) }

  it "rejects a future date" do
    expect(build(:supplier_payment, paid_on: Date.tomorrow)).not_to be_valid
  end
end
