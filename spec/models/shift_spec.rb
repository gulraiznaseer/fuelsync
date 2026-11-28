require "rails_helper"

RSpec.describe Shift do
  subject { build(:shift) }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to belong_to(:user) }
  it { is_expected.to belong_to(:opened_by).class_name("User") }
  it { is_expected.to belong_to(:closed_by).class_name("User").optional }
  it { is_expected.to have_many(:nozzle_readings).dependent(:destroy) }
  it { is_expected.to have_many(:sales).dependent(:restrict_with_error) }

  it "is open until ended_at is set" do
    expect(build(:shift)).to be_open
    expect(build(:shift, :closed)).to be_closed
  end

  it "allows only one open shift per user" do
    shift = create(:shift)
    expect(build(:shift, station: shift.station, user: shift.user)).not_to be_valid
  end

  it "enforces one open shift per user in the database" do
    shift = create(:shift)
    duplicate = build(:shift, station: shift.station, user: shift.user, company: shift.company)
    expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
  end

  it "allows a new shift once the previous one is closed" do
    shift = create(:shift, :closed)
    expect(build(:shift, station: shift.station, user: shift.user)).to be_valid
  end

  it "requires the user to work at the station" do
    expect(build(:shift, user: create(:user, :attendant))).not_to be_valid
  end
end
