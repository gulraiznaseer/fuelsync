require "rails_helper"

RSpec.describe Sale do
  let(:reading) { create(:nozzle_reading) }

  subject { build(:sale, reading: reading) }

  it { is_expected.to belong_to(:shift) }
  it { is_expected.to belong_to(:nozzle) }
  it { expect(build(:sale, :card, reading: reading)).to belong_to(:customer).optional }
  it { is_expected.to belong_to(:card_machine).optional }

  it "requires a customer for credit sales" do
    expect(build(:sale, reading: reading, customer: nil)).not_to be_valid
  end

  it "requires card machine, invoice and batch for card sales" do
    expect(build(:sale, :card, reading: reading, invoice_number: nil)).not_to be_valid
    expect(build(:sale, :card, reading: reading, card_machine: nil)).not_to be_valid
    expect(build(:sale, :card, reading: reading)).to be_valid
  end

  it "rejects a duplicate invoice + batch on the same card machine" do
    first = create(:sale, :card, reading: reading, invoice_number: "77", batch_number: "B9")
    expect(build(:sale, :card, reading: reading, card_machine: first.card_machine, invoice_number: "77", batch_number: "b9")).not_to be_valid
    expect(build(:sale, :card, reading: reading, card_machine: first.card_machine, invoice_number: "77", batch_number: "B10")).to be_valid
  end

  it "requires the nozzle to be part of the shift" do
    other = create(:nozzle, pump: create(:pump, station: reading.shift.station))
    expect(build(:sale, reading: reading, nozzle: other)).not_to be_valid
  end

  it "requires the customer to belong to the shift's station" do
    expect(build(:sale, reading: reading, customer: create(:customer))).not_to be_valid
  end

  it "rejects unknown payment methods (cash is derived from meters)" do
    expect(build(:sale, reading: reading, payment_method: "cash")).not_to be_valid
  end
end
