require "rails_helper"

RSpec.describe FuelType do
  subject { build(:fuel_type) }

  it { is_expected.to have_many(:tanks).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name).case_insensitive }
  it { is_expected.to validate_presence_of(:unit) }

  it "defaults the unit to litre" do
    expect(FuelType.new.unit).to eq("litre")
  end
end
