require "rails_helper"

RSpec.describe User do
  subject { build(:user) }

  it { expect(build(:user, :super_admin)).to belong_to(:company).optional }
  it { expect(build(:user, :admin)).to belong_to(:station).optional }
  it { is_expected.to have_many(:sessions).dependent(:destroy) }
  it { is_expected.to validate_presence_of(:name) }
  it { is_expected.to validate_presence_of(:email_address) }
  it { is_expected.to validate_uniqueness_of(:email_address).ignoring_case_sensitivity }
  it { is_expected.to have_secure_password }

  it "normalizes the email address" do
    expect(build(:user, email_address: "  Ali@Example.COM ").email_address).to eq("ali@example.com")
  end

  it "requires a password of at least 8 characters" do
    expect(build(:user, password: "short")).not_to be_valid
  end

  it "rejects unknown roles" do
    expect(build(:user, role: "owner")).not_to be_valid
  end

  describe "role scoping" do
    it "requires a station for managers and attendants" do
      expect(build(:user, :manager, station: nil, company: create(:company))).not_to be_valid
      expect(build(:user, :attendant, station: nil, company: create(:company))).not_to be_valid
    end

    it "requires a company for admins but not a station" do
      expect(build(:user, :admin, company: nil)).not_to be_valid
      expect(build(:user, :admin)).to be_valid
    end

    it "clears company and station for super admins" do
      user = create(:user, :super_admin)
      expect(user.company).to be_nil
      expect(user.station).to be_nil
    end

    it "clears the station for admins" do
      user = create(:user, :admin, station: create(:station))
      expect(user.station).to be_nil
    end

    it "requires the station to belong to the user's company" do
      user = build(:user, :manager, station: create(:station), company: create(:company))
      expect(user).not_to be_valid
      expect(user.errors[:station]).to include("must belong to the same company")
    end

    it "is enforced by database constraints too" do
      user = create(:user, :manager)
      expect { user.update_columns(station_id: nil) }.to raise_error(ActiveRecord::StatementInvalid, /users_station_required/)
    end
  end

  describe "#can_sign_in?" do
    it "is true for an active user of an active company" do
      expect(create(:user)).to be_can_sign_in
    end

    it "is false for an inactive user" do
      expect(create(:user, :inactive)).not_to be_can_sign_in
    end

    it "is false when the company is inactive" do
      user = create(:user, :admin, company: create(:company, :inactive))
      expect(user).not_to be_can_sign_in
    end

    it "is true for an active super admin" do
      expect(create(:user, :super_admin)).to be_can_sign_in
    end
  end

  describe "#can_modify_records?" do
    it "is always true for admins" do
      expect(build(:user, :admin)).to be_can_modify_records
    end

    it "is true for other users only when granted" do
      expect(build(:user, :manager)).not_to be_can_modify_records
      expect(build(:user, :manager, :can_modify)).to be_can_modify_records
    end

    it "is false for super admins (read-only on company data)" do
      expect(create(:user, :super_admin, can_modify_records: true)).not_to be_can_modify_records
    end
  end
end
