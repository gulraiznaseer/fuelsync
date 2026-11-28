require "rails_helper"

RSpec.describe Payments::Record do
  let(:customer) { create(:customer) }
  let(:user) { create(:user, :manager, station: customer.station) }

  it "records a payment that reduces the balance" do
    result = described_class.call(payment: customer.payments.build(amount: 1_000, paid_on: Time.zone.today, payment_method: "cheque"), user: user)
    expect(result).to be_success
    expect(result.record.received_by).to eq(user)
    expect(customer.balance).to eq(-1_000)
  end

  it "is idempotent on client_uuid" do
    uuid = SecureRandom.uuid
    2.times do
      described_class.call(payment: customer.payments.build(amount: 1_000, paid_on: Time.zone.today, payment_method: "cash", client_uuid: uuid), user: user)
    end
    expect(Payment.count).to eq(1)
  end

  it "fails on invalid input" do
    expect(described_class.call(payment: customer.payments.build(amount: 0, paid_on: Time.zone.today, payment_method: "cash"), user: user)).to be_failure
  end
end
