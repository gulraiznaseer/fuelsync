require "rails_helper"

RSpec.describe Customer do
  subject { build(:customer) }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to have_many(:sales).dependent(:restrict_with_error) }
  it { is_expected.to have_many(:payments).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:name) }

  it "has no credit limit column" do
    expect(Customer.column_names).not_to include("credit_limit")
  end

  describe "balance = credit sales − payments" do
    let(:reading) { create(:nozzle_reading, rate_per_litre: 250) }
    let(:customer) { create(:customer, station: reading.shift.station) }

    it "tracks unlimited credit" do
      create(:sale, reading: reading, customer: customer, litres: 100)   # 25,000
      create(:sale, reading: reading, customer: customer, litres: 1_000) # 250,000
      create(:sale, :card, reading: reading, litres: 10)                 # card: not credit
      create(:payment, customer: customer, amount: 75_000)

      expect(customer.balance).to eq(200_000)
      expect(Customer.balances[customer.id]).to eq(200_000)
    end
  end

  describe ".tank_return_for" do
    it "creates one built-in customer per station" do
      station = create(:station)
      first = Customer.tank_return_for(station)
      expect(Customer.tank_return_for(station)).to eq(first)
      expect(first).to be_tank_return
    end
  end
end
