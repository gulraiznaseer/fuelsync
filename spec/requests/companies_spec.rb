require "rails_helper"

RSpec.describe "Companies" do
  let!(:company) { create(:company, name: "Acme Fuels") }

  context "as super admin" do
    before { sign_in(create(:user, :super_admin)) }

    it "lists and creates companies" do
      get companies_path
      expect(response.body).to include("Acme Fuels")

      post companies_path, params: { company: { name: "New Co", max_stations: 3 } }
      expect(Company.find_by(name: "New Co").max_stations).to eq(3)
    end

    it "deactivates a company" do
      patch company_path(company), params: { company: { active: "0" } }
      expect(company.reload).not_to be_active
    end

    it "starts and stops viewing a company" do
      post view_company_path(company)
      expect(session[:viewing_company_id]).to eq(company.id)
      delete stop_viewing_companies_path
      expect(session[:viewing_company_id]).to be_nil
    end
  end

  context "as admin" do
    before { sign_in(create(:user, :admin, company: company)) }

    it "cannot list or create companies" do
      get companies_path
      expect(response).to redirect_to(root_path)
      post companies_path, params: { company: { name: "New Co" } }
      expect(Company.find_by(name: "New Co")).to be_nil
    end

    it "cannot change its own station limit" do
      patch company_path(company), params: { company: { max_stations: 99 } }
      expect(company.reload.max_stations).not_to eq(99)
    end
  end
end
