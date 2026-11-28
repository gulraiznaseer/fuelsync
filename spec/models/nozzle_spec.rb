require "rails_helper"

RSpec.describe Nozzle do
  subject { build(:nozzle) }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to belong_to(:tank) }
  it { is_expected.to have_many(:nozzle_readings).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:label) }

  it "has no pumps table" do
    expect(ActiveRecord::Base.connection.table_exists?(:pumps)).to be false
  end

  it "requires a unique label per station" do
    nozzle = create(:nozzle, label: "Nozzle A")
    expect(build(:nozzle, station: nozzle.station, label: "nozzle a")).not_to be_valid
    expect(build(:nozzle, label: "Nozzle A")).to be_valid
  end

  it "requires the tank to be in the same station" do
    expect(build(:nozzle, tank: create(:tank))).not_to be_valid
  end

  it "shows its fuel in the name" do
    tank = create(:tank, fuel_type: create(:fuel_type, name: "Diesel"))
    nozzle = create(:nozzle, label: "Nozzle 1", station: tank.station, tank: tank)
    expect(nozzle.name).to eq("Nozzle 1 (Diesel)")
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
