require "rails_helper"

RSpec.describe "Tanks" do
  let(:company) { create(:company) }
  let(:station) { create(:station, company: company) }
  let(:other_station) { create(:station, company: company) }
  let(:fuel_type) { create(:fuel_type) }
  let!(:tank) { create(:tank, station: station, label: "Mine") }
  let!(:other_tank) { create(:tank, station: other_station, label: "Theirs") }
  let(:params) { { tank: { station_id: other_station.id, fuel_type_id: fuel_type.id, label: "New", capacity_litres: 15_000, opening_stock: "1000", opening_cost: "260" } } }

  context "as manager" do
    before { sign_in(create(:user, :manager, station: station)) }

    it "lists only its station's tanks" do
      get tanks_path
      expect(response.body).to include("Mine")
      expect(response.body).not_to include("Theirs")
    end

    it "creates a tank in its own station even if another station is sent" do
      post tanks_path, params: params
      created = Tank.find_by(label: "New")
      expect(created.station).to eq(station)
      expect(created.current_stock_litres).to eq(1_000)
    end

    it "cannot view another station's tank" do
      get tank_path(other_tank)
      expect(response).to redirect_to(root_path)
    end

    it "cannot change stock directly" do
      patch tank_path(tank), params: { tank: { current_stock_litres: 9_999 } }
      expect(tank.reload.current_stock_litres).to eq(0)
    end
  end

  context "as admin" do
    before { sign_in(create(:user, :admin, company: company)) }

    it "creates a tank in any of its stations" do
      post tanks_path, params: params
      expect(Tank.find_by(label: "New").station).to eq(other_station)
    end

    it "cannot create a tank in another company's station" do
      post tanks_path, params: params.deep_merge(tank: { station_id: create(:station).id })
      expect(Tank.unscoped.find_by(label: "New")).to be_nil
    end
  end

  context "as attendant" do
    before { sign_in(create(:user, :attendant, station: station)) }

    it "can view tanks but not create them" do
      get tank_path(tank)
      expect(response).to have_http_status(:ok)
      post tanks_path, params: params
      expect(Tank.find_by(label: "New")).to be_nil
    end
  end
end
