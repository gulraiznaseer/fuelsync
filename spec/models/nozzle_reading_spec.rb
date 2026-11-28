require "rails_helper"

RSpec.describe NozzleReading do
  subject { build(:nozzle_reading) }

  it { is_expected.to belong_to(:shift) }
  it { is_expected.to belong_to(:nozzle) }

  it "requires closing meter >= opening meter" do
    expect(build(:nozzle_reading, opening_meter: 100, closing_meter: 99.99)).not_to be_valid
    expect(build(:nozzle_reading, opening_meter: 100, closing_meter: 100)).to be_valid
  end

  it "has a database check for closing >= opening" do
    reading = create(:nozzle_reading, opening_meter: 100)
    expect { reading.update_column(:closing_meter, 50) }.to raise_error(ActiveRecord::StatementInvalid, /closing_gte_opening/)
  end

  it "computes litres and amount from meters" do
    reading = build(:nozzle_reading, opening_meter: 1_000, closing_meter: 1_123.45, rate_per_litre: 260)
    expect(reading.litres).to eq(BigDecimal("123.45"))
    expect(reading.amount).to eq(BigDecimal("32097.00"))
  end

  it "lets a nozzle be in only one open shift (database)" do
    reading = create(:nozzle_reading)
    other_shift = create(:shift, station: reading.shift.station)
    expect { create(:nozzle_reading, shift: other_shift, nozzle: reading.nozzle) }.to raise_error(ActiveRecord::RecordNotUnique)
  end
end
