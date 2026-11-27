require "rails_helper"

RSpec.describe "Users" do
  let(:company) { create(:company) }
  let(:station) { create(:station, company: company) }
  let(:other_station) { create(:station, company: company) }
  let(:new_user) { { name: "New Person", email_address: "new@example.com", password: "password123" } }

  context "as super admin" do
    let(:user) { create(:user, :super_admin) }

    before { sign_in(user) }

    it "creates an admin for a company" do
      post users_path, params: { user: new_user.merge(company_id: company.id) }
      created = User.find_by(email_address: "new@example.com")
      expect(created).to be_admin
      expect(created.company).to eq(company)
    end

    it "can only create admins (role param is ignored)" do
      post users_path, params: { user: new_user.merge(company_id: company.id, role: "manager") }
      expect(User.find_by(email_address: "new@example.com")).to be_admin
    end
  end

  context "as admin" do
    let(:user) { create(:user, :admin, company: company) }

    before { sign_in(user) }

    it "creates a manager for one of its stations" do
      post users_path, params: { user: new_user.merge(role: "manager", station_id: station.id) }
      created = User.find_by(email_address: "new@example.com")
      expect(created).to be_manager
      expect(created.company).to eq(company)
    end

    it "cannot create a super admin" do
      post users_path, params: { user: new_user.merge(role: "super_admin") }
      expect(User.find_by(email_address: "new@example.com")).to be_nil
    end

    it "cannot assign a station of another company" do
      post users_path, params: { user: new_user.merge(role: "manager", station_id: create(:station).id) }
      expect(User.find_by(email_address: "new@example.com")).to be_nil
    end

    it "grants the edit/delete permission" do
      manager = create(:user, :manager, station: station)
      patch user_path(manager), params: { user: { can_modify_records: "1" } }
      expect(manager.reload.can_modify_records).to be true
    end

    it "resets a password" do
      manager = create(:user, :manager, station: station)
      patch user_path(manager), params: { user: { password: "newpass123" } }
      expect(manager.reload.authenticate("newpass123")).to be_truthy
    end

    it "keeps the password when left blank" do
      manager = create(:user, :manager, station: station)
      patch user_path(manager), params: { user: { name: "Renamed", password: "" } }
      expect(manager.reload.authenticate("password123")).to be_truthy
    end

    it "deactivates a user" do
      manager = create(:user, :manager, station: station)
      patch user_path(manager), params: { user: { active: "0" } }
      expect(manager.reload).not_to be_active
    end

    it "cannot deactivate or demote itself" do
      patch user_path(user), params: { user: { active: "0", role: "attendant" } }
      expect(user.reload).to be_active.and be_admin
    end

    it "cannot edit users of another company" do
      outsider = create(:user, :manager)
      patch user_path(outsider), params: { user: { name: "Hacked" } }
      expect(outsider.reload.name).not_to eq("Hacked")
    end

    it "does not see users of another company" do
      outsider = create(:user, :manager, name: "Outsider Person")
      get users_path
      expect(response.body).not_to include(outsider.name)
    end
  end

  context "as manager" do
    let(:user) { create(:user, :manager, station: station) }

    before { sign_in(user) }

    it "creates an attendant for its own station even if another station is sent" do
      post users_path, params: { user: new_user.merge(role: "manager", station_id: other_station.id) }
      created = User.find_by(email_address: "new@example.com")
      expect(created).to be_attendant
      expect(created.station).to eq(station)
    end

    it "resets its attendant's password" do
      attendant = create(:user, :attendant, station: station)
      patch user_path(attendant), params: { user: { password: "newpass123" } }
      expect(attendant.reload.authenticate("newpass123")).to be_truthy
    end

    it "cannot edit attendants of another station" do
      attendant = create(:user, :attendant, station: other_station)
      patch user_path(attendant), params: { user: { name: "Hacked" } }
      expect(attendant.reload.name).not_to eq("Hacked")
    end

    it "cannot grant the edit/delete permission" do
      attendant = create(:user, :attendant, station: station)
      patch user_path(attendant), params: { user: { can_modify_records: "1" } }
      expect(attendant.reload.can_modify_records).to be false
    end

    it "lists only its station's users" do
      create(:user, :attendant, station: other_station, name: "Far Away")
      get users_path
      expect(response.body).not_to include("Far Away")
    end
  end

  context "as attendant" do
    let(:user) { create(:user, :attendant, station: station) }

    before { sign_in(user) }

    it "cannot create users" do
      post users_path, params: { user: new_user }
      expect(response).to redirect_to(root_path)
      expect(User.find_by(email_address: "new@example.com")).to be_nil
    end

    it "can view its own profile" do
      get user_path(user)
      expect(response).to have_http_status(:ok)
    end
  end
end

RSpec.describe "New user page" do
  it "opens for admins and managers, not attendants" do
    station = create(:station)
    { create(:user, :admin, company: station.company) => :ok,
      create(:user, :manager, station: station) => :ok,
      create(:user, :super_admin) => :ok,
      create(:user, :attendant, station: station) => :see_other }.each do |user, status|
      sign_in(user)
      get new_user_path
      expect(response).to have_http_status(status), "#{user.role} got #{response.status}"
      delete session_path
    end
  end
end
