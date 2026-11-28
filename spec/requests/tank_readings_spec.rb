require "rails_helper"

RSpec.describe "Dips (tank readings)" do
  let(:company) { create(:company) }
  let(:station) { create(:station, company: company) }
  let!(:tank) { create(:tank, station: station, capacity_litres: 10_000, stock: 5_000) }
  let!(:other_tank) { create(:tank, station: create(:station, company: company), stock: 5_000) }

  context "as manager" do
    before { sign_in(create(:user, :manager, station: station)) }

    it "records a dip and sets stock" do
      post tank_readings_path, params: { tank_reading: { tank_id: tank.id, dip_litres: 4_970 } }
      expect(tank.reload.current_stock_litres).to eq(4_970)
      expect(TankReading.last.variance_litres).to eq(-30)
    end

    it "cannot dip another station's tank" do
      post tank_readings_path, params: { tank_reading: { tank_id: other_tank.id, dip_litres: 1 } }
      expect(other_tank.reload.current_stock_litres).to eq(5_000)
    end
  end

  context "as attendant" do
    before { sign_in(create(:user, :attendant, station: station)) }

    it "cannot record dips" do
      post tank_readings_path, params: { tank_reading: { tank_id: tank.id, dip_litres: 1 } }
      expect(response).to redirect_to(root_path)
      expect(tank.reload.current_stock_litres).to eq(5_000)
    end
  end

  context "as admin" do
    let(:admin) { create(:user, :admin, company: company) }

    before { sign_in(admin) }

    it "corrects and deletes a dip, adjusting stock" do
      reading = TankReadings::Record.call(reading: TankReading.new(tank: tank, dip_litres: 4_900), user: admin).record
      patch tank_reading_path(reading), params: { tank_reading: { dip_litres: 4_800 } }
      expect(tank.reload.current_stock_litres).to eq(4_800)

      delete tank_reading_path(reading)
      expect(tank.reload.current_stock_litres).to eq(5_000)
    end
  end
end
