require "rails_helper"

RSpec.describe FuelPurchase do
  subject { build(:fuel_purchase) }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to belong_to(:tank) }
  it { is_expected.to belong_to(:supplier) }
  it { is_expected.to belong_to(:created_by).class_name("User") }
  it { is_expected.to validate_numericality_of(:invoice_litres).is_greater_than(0) }
  it { is_expected.to validate_numericality_of(:received_litres).is_greater_than(0) }
  it { is_expected.to validate_numericality_of(:rate_per_litre).is_greater_than(0) }
  it { is_expected.to validate_presence_of(:purchased_on) }

  it "calculates total = invoice litres × rate" do
    purchase = build(:fuel_purchase, invoice_litres: "5000.5", rate_per_litre: "265.55")
    purchase.validate
    expect(purchase.total_amount).to eq(BigDecimal("1327882.78"))
  end

  it "reports shortage and total cost with freight" do
    purchase = build(:fuel_purchase, :with_shortage, :with_freight, invoice_litres: 5000, rate_per_litre: 100)
    purchase.validate
    expect(purchase.shortage_litres).to eq(50)
    expect(purchase.total_cost).to eq(503_500)
  end

  it "rejects a future date" do
    expect(build(:fuel_purchase, purchased_on: Date.tomorrow)).not_to be_valid
  end

  it "requires the tank to belong to the station" do
    expect(build(:fuel_purchase, station: create(:station))).not_to be_valid
  end

  describe "invoice number" do
    it "is optional" do
      expect(build(:fuel_purchase, invoice_number: " ")).to be_valid
    end

    it "is unique per station" do
      purchase = create(:fuel_purchase, invoice_number: "A1")
      expect(build(:fuel_purchase, tank: create(:tank, station: purchase.station), invoice_number: "a1")).not_to be_valid
      expect(build(:fuel_purchase, invoice_number: "A1")).to be_valid
    end
  end
end
