require "rails_helper"

RSpec.describe "Stations" do
  let(:company) { create(:company) }
  let!(:station) { create(:station, company: company, name: "Alpha") }
  let!(:other_station) { create(:station, company: company, name: "Bravo") }
  let!(:foreign_station) { create(:station, name: "Foreign") }
  let(:valid_params) { { station: { name: "New One", city: "Karachi" } } }

  context "as admin" do
    let(:user) { create(:user, :admin, company: company) }

    before { sign_in(user) }

    it "lists only the company's stations" do
      get stations_path
      expect(response.body).to include("Alpha", "Bravo")
      expect(response.body).not_to include("Foreign")
    end

    it "cannot open another company's station" do
      get station_path(foreign_station)
      expect(response).to have_http_status(:not_found)
    end

    it "creates a station inside its company" do
      expect { post stations_path, params: valid_params }.to change(Station.unscoped, :count).by(1)
      expect(Station.unscoped.last.company).to eq(company)
    end

    it "cannot exceed the station limit" do
      company.update!(max_stations: 2)
      expect { post stations_path, params: valid_params }.not_to change(Station.unscoped, :count)
      expect(response).to have_http_status(:unprocessable_entity)
    end

    it "updates a station" do
      patch station_path(station), params: { station: { city: "Multan" } }
      expect(station.reload.city).to eq("Multan")
    end

    it "cannot move a station to another company" do
      patch station_path(station), params: { station: { company_id: foreign_station.company_id } }
      expect(station.reload.company).to eq(company)
    end
  end

  context "as manager" do
    let(:user) { create(:user, :manager, station: station) }

    before { sign_in(user) }

    it "sees only its own station" do
      get stations_path
      expect(response.body).to include("Alpha")
      expect(response.body).not_to include("Bravo")
    end

    it "cannot view another station" do
      get station_path(other_station)
      expect(response).to redirect_to(root_path)
    end

    it "cannot create or update stations" do
      expect { post stations_path, params: valid_params }.not_to change(Station.unscoped, :count)
      patch station_path(station), params: { station: { city: "Multan" } }
      expect(station.reload.city).to eq("Lahore")
    end
  end

  context "as attendant" do
    let(:user) { create(:user, :attendant, station: station) }

    before { sign_in(user) }

    it "cannot create stations" do
      expect { post stations_path, params: valid_params }.not_to change(Station.unscoped, :count)
      expect(response).to redirect_to(root_path)
    end
  end

  context "as super admin" do
    let(:user) { create(:user, :super_admin) }

    before { sign_in(user) }

    it "can read stations of any company" do
      get station_path(foreign_station)
      expect(response).to have_http_status(:ok)
    end

    it "cannot edit company data" do
      patch station_path(station), params: { station: { city: "Multan" } }
      expect(station.reload.city).to eq("Lahore")
    end

    it "sees only the viewed company's stations while viewing it" do
      post view_company_path(company)
      get stations_path
      expect(response.body).to include("Alpha")
      expect(response.body).not_to include("Foreign")
    end
  end
end
