require "rails_helper"

RSpec.describe "Reports" do
  let(:company) { create(:company) }
  let(:station) { create(:station, company: company, name: "Home Station") }
  let(:other_station) { create(:station, company: company, name: "Far Station") }
  let!(:home_customer) { create(:customer, station: station, name: "Home Customer") }
  let!(:far_customer) { create(:customer, station: other_station, name: "Far Customer") }
  let(:paths) do
    [ reports_path, daily_sales_reports_path, stock_movement_reports_path, credit_balances_reports_path(include_zero: "1"), supplier_balances_reports_path ]
  end

  context "as admin" do
    before { sign_in(create(:user, :admin, company: company)) }

    it "opens every report" do
      paths.each do |path|
        get path
        expect(response).to have_http_status(:ok), path
      end
    end

    it "downloads CSV" do
      get daily_sales_reports_path(format: :csv, from: "2026-11-01", to: "2026-11-28")
      expect(response.media_type).to eq("text/csv")
      expect(response.headers["Content-Disposition"]).to include("daily-sales_2026-11-01_to_2026-11-28.csv")
    end

    it "filters by station" do
      get credit_balances_reports_path(include_zero: "1", station_id: other_station.id)
      expect(response.body).to include("Far Customer")
      expect(response.body).not_to include("Home Customer")
    end
  end

  context "as manager" do
    before { sign_in(create(:user, :manager, station: station)) }

    it "sees only its own station even when asking for another" do
      get credit_balances_reports_path(include_zero: "1", station_id: other_station.id)
      expect(response.body).to include("Home Customer")
      expect(response.body).not_to include("Far Customer")
    end

    it "exports only its station in CSV" do
      get credit_balances_reports_path(format: :csv, include_zero: "1")
      expect(response.body).to include("Home Customer")
      expect(response.body).not_to include("Far Customer")
    end
  end

  context "as attendant" do
    before { sign_in(create(:user, :attendant, station: station)) }

    it "cannot open reports" do
      paths.each do |path|
        get path
        expect(response).to redirect_to(root_path), path
      end
    end
  end
end
