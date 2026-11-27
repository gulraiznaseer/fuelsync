require "rails_helper"

RSpec.describe Station do
  subject { build(:station) }

  it { is_expected.to belong_to(:company) }
  it { is_expected.to have_many(:users).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:city) }

  it "requires a unique name within the same company (case-insensitive)" do
    station = create(:station, name: "Main")
    expect(build(:station, company: station.company, name: "main")).not_to be_valid
    expect(build(:station, name: "Main")).to be_valid
  end

  it "cannot exceed the company's station limit" do
    company = create(:company, max_stations: 1)
    create(:station, company: company)
    extra = build(:station, company: company)

    expect(extra).not_to be_valid
    expect(extra.errors[:base].first).to include("Station limit reached")
  end

  describe "tenant scoping" do
    it "only returns stations of the current company" do
      mine = create(:station)
      create(:station)

      ActsAsTenant.with_tenant(mine.company) do
        expect(Station.all).to contain_exactly(mine)
      end
    end
  end
end
