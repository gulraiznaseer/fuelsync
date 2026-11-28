require "rails_helper"

RSpec.describe "Nozzles" do
  let(:company) { create(:company) }
  let(:station) { create(:station, company: company) }
  let(:other_station) { create(:station, company: company) }
  let!(:tank) { create(:tank, station: station) }
  let!(:other_tank) { create(:tank, station: other_station) }

  context "as manager" do
    before { sign_in(create(:user, :manager, station: station)) }

    it "adds a nozzle to its own station" do
      post nozzles_path, params: { nozzle: { label: "Nozzle 1", tank_id: tank.id, initial_meter: "0", station_id: other_station.id } }
      expect(Nozzle.find_by(label: "Nozzle 1")).to have_attributes(station: station, initial_meter: 0)
    end

    it "cannot attach a nozzle to another station's tank" do
      post nozzles_path, params: { nozzle: { label: "Nozzle 1", tank_id: other_tank.id } }
      expect(Nozzle.count).to eq(0)
    end

    it "lists only its station's nozzles" do
      create(:nozzle, station: other_station, tank: other_tank, label: "Far Nozzle")
      get nozzles_path
      expect(response.body).not_to include("Far Nozzle")
    end

    it "cannot change tank or initial meter once the nozzle was used" do
      forecourt_nozzle = create(:nozzle, station: station, tank: tank, initial_meter: 500)
      shift = create(:shift, station: station)
      create(:nozzle_reading, shift: shift, nozzle: forecourt_nozzle)
      patch nozzle_path(forecourt_nozzle), params: { nozzle: { initial_meter: "1", label: "Renamed" } }
      expect(forecourt_nozzle.reload).to have_attributes(initial_meter: 500, label: "Renamed")
    end
  end

  context "as admin" do
    before { sign_in(create(:user, :admin, company: company)) }

    it "adds a nozzle to any of its stations" do
      post nozzles_path, params: { nozzle: { label: "Nozzle 9", tank_id: other_tank.id, station_id: other_station.id } }
      expect(Nozzle.find_by(label: "Nozzle 9").station).to eq(other_station)
    end
  end

  context "as attendant" do
    before { sign_in(create(:user, :attendant, station: station)) }

    it "cannot add nozzles" do
      post nozzles_path, params: { nozzle: { label: "Nozzle 1", tank_id: tank.id } }
      expect(response).to redirect_to(root_path)
      expect(Nozzle.count).to eq(0)
    end
  end
end
