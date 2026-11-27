require "rails_helper"

RSpec.describe Company do
  subject { build(:company) }

  it { is_expected.to have_many(:stations).dependent(:restrict_with_error) }
  it { is_expected.to have_many(:users).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_uniqueness_of(:name).case_insensitive }
  it { is_expected.to validate_numericality_of(:max_stations).only_integer.is_greater_than_or_equal_to(1) }

  describe "#station_limit_reached?" do
    let(:company) { create(:company, max_stations: 1) }

    it "is false below the limit and true at the limit" do
      expect(company.station_limit_reached?).to be false
      create(:station, company: company)
      expect(company.station_limit_reached?).to be true
    end
  end
end
