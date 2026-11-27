require "rails_helper"
require "cancan/matchers"

RSpec.describe Ability do
  subject(:ability) { described_class.new(user) }

  let(:company) { create(:company) }
  let(:station) { create(:station, company: company) }
  let(:other_station) { create(:station, company: company) }
  let(:other_company_station) { create(:station) }

  context "as super admin" do
    let(:user) { create(:user, :super_admin) }

    it { is_expected.to be_able_to(:manage, Company) }
    it { is_expected.to be_able_to(:read, station) }
    it { is_expected.not_to be_able_to(:update, station) }
    it { is_expected.not_to be_able_to(:create, Station.new(company: company)) }
    it { is_expected.to be_able_to(:create, User.new(role: "admin", company: company)) }
    it { is_expected.not_to be_able_to(:create, User.new(role: "manager", company: company, station: station)) }
    it { is_expected.to be_able_to(:manage, Setting.new(company: nil)) }
    it { is_expected.not_to be_able_to(:manage, Setting.new(company: company)) }
  end

  context "as admin" do
    let(:user) { create(:user, :admin, company: company) }

    it { is_expected.to be_able_to(:manage, station) }
    it { is_expected.not_to be_able_to(:read, other_company_station) }
    it { is_expected.not_to be_able_to(:destroy, station) }
    it { is_expected.not_to be_able_to(:manage, Company) }
    it { is_expected.to be_able_to(:show, company) }
    it { is_expected.not_to be_able_to(:index, Company) }
    it { is_expected.to be_able_to(:create, User.new(role: "manager", company: company, station: station)) }
    it { is_expected.to be_able_to(:create, User.new(role: "admin", company: company)) }
    it { is_expected.not_to be_able_to(:create, User.new(role: "super_admin")) }
    it { is_expected.not_to be_able_to(:update, create(:user, :manager)) }
    it { is_expected.to be_able_to(:manage, Setting.new(company: company)) }
    it { is_expected.not_to be_able_to(:manage, Setting.new(company: nil)) }
  end

  context "as manager" do
    let(:user) { create(:user, :manager, station: station) }

    it { is_expected.to be_able_to(:read, station) }
    it { is_expected.not_to be_able_to(:update, station) }
    it { is_expected.not_to be_able_to(:read, other_station) }
    it { is_expected.to be_able_to(:create, User.new(role: "attendant", company: company, station: station)) }
    it { is_expected.not_to be_able_to(:create, User.new(role: "attendant", company: company, station: other_station)) }
    it { is_expected.not_to be_able_to(:create, User.new(role: "manager", company: company, station: station)) }
    it { is_expected.not_to be_able_to(:manage, Setting) }
  end

  context "as attendant" do
    let(:user) { create(:user, :attendant, station: station) }

    it { is_expected.to be_able_to(:read, station) }
    it { is_expected.to be_able_to(:read, user) }
    it { is_expected.not_to be_able_to(:create, User) }
    it { is_expected.not_to be_able_to(:read, create(:user, station: station)) }
  end

  context "when the user is inactive" do
    let(:user) { create(:user, :admin, :inactive, company: company) }

    it { is_expected.not_to be_able_to(:read, station) }
  end
end
