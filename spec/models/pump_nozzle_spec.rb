require "rails_helper"

RSpec.describe Pump do
  subject { build(:pump) }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to have_many(:nozzles).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:label) }

  it "rejects unknown statuses" do
    expect(build(:pump, status: "broken")).not_to be_valid
  end
end

RSpec.describe Nozzle do
  subject { build(:nozzle) }

  it { is_expected.to belong_to(:pump) }
  it { is_expected.to belong_to(:tank) }
  it { is_expected.to have_many(:nozzle_readings).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:label) }

  it "requires the tank to be in the pump's station" do
    expect(build(:nozzle, tank: create(:tank))).not_to be_valid
  end

  describe "#last_meter" do
    let(:forecourt) { build_forecourt }
    let(:nozzle) { forecourt.nozzles.first }

    it "is the initial meter before any shift" do
      expect(nozzle.last_meter).to eq(1_000)
    end

    it "is the last closing meter after a shift" do
      shift = open_shift(forecourt)
      Shifts::Close.call(shift: shift, closing_meters: shift.nozzle_readings.to_h { |r| [ r.id, 1_050 ] }, cash_submitted: 26_000, user: forecourt.attendant)
      expect(nozzle.reload.last_meter).to eq(1_050)
    end
  end
end
