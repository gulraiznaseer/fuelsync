require "rails_helper"

RSpec.describe TankReading do
  subject { build(:tank_reading) }

  it { is_expected.to belong_to(:tank) }
  it { is_expected.to belong_to(:recorded_by).class_name("User") }
  it { is_expected.to validate_numericality_of(:dip_litres).is_greater_than_or_equal_to(0) }

  it "exposes variance = dip − book" do
    expect(build(:tank_reading, dip_litres: 980, book_litres: 1_000).variance_litres).to eq(-20)
  end

  it "stores the variance in the database too" do
    reading = create(:tank_reading, dip_litres: 1_010, book_litres: 1_000)
    expect(reading.reload.read_attribute(:variance_litres)).to eq(10)
  end

  it "rejects a dip above tank capacity" do
    expect(build(:tank_reading, tank: create(:tank, capacity_litres: 500), dip_litres: 501)).not_to be_valid
  end
end
