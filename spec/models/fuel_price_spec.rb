require "rails_helper"

RSpec.describe FuelPrice do
  subject { build(:fuel_price) }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to belong_to(:fuel_type) }
  it { is_expected.to belong_to(:created_by).class_name("User") }
  it { is_expected.to validate_numericality_of(:price_per_litre).is_greater_than(0) }
  it { is_expected.to validate_presence_of(:effective_from) }

  describe ".for" do
    let(:station) { create(:station) }
    let(:fuel_type) { create(:fuel_type) }

    before do
      create(:fuel_price, station: station, fuel_type: fuel_type, price_per_litre: 250, effective_from: 10.days.ago.to_date)
      create(:fuel_price, station: station, fuel_type: fuel_type, price_per_litre: 260, effective_from: 2.days.ago.to_date)
      create(:fuel_price, station: station, fuel_type: fuel_type, price_per_litre: 280, effective_from: Time.zone.tomorrow)
    end

    it "returns the latest price effective on or before the date" do
      expect(FuelPrice.for(station: station, fuel_type: fuel_type).price_per_litre).to eq(260)
      expect(FuelPrice.for(station: station, fuel_type: fuel_type, on: 5.days.ago.to_date).price_per_litre).to eq(250)
      expect(FuelPrice.for(station: station, fuel_type: fuel_type, on: Time.zone.tomorrow).price_per_litre).to eq(280)
    end

    it "is per station" do
      expect(FuelPrice.for(station: create(:station), fuel_type: fuel_type)).to be_nil
    end
  end

  it "allows one price per station, fuel and day" do
    price = create(:fuel_price)
    expect(build(:fuel_price, station: price.station, fuel_type: price.fuel_type, effective_from: price.effective_from)).not_to be_valid
  end
end
