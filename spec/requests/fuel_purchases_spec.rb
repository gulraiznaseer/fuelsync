require "rails_helper"

RSpec.describe "Fuel purchases" do
  let(:company) { create(:company) }
  let(:station) { create(:station, company: company) }
  let(:other_station) { create(:station, company: company) }
  let!(:tank) { create(:tank, station: station, capacity_litres: 20_000) }
  let!(:other_tank) { create(:tank, station: other_station, capacity_litres: 20_000) }
  let(:supplier) { create(:supplier, company: company) }

  def purchase_params(tank_id = tank.id, **extra)
    { fuel_purchase: { tank_id: tank_id, supplier_id: supplier.id, invoice_number: "INV-9", invoice_litres: 5_000,
                       received_litres: 5_000, rate_per_litre: 260, purchased_on: Time.zone.today.iso8601 }.merge(extra) }
  end

  context "as manager" do
    let(:manager) { create(:user, :manager, station: station) }

    before { sign_in(manager) }

    it "records a purchase and increases stock" do
      post fuel_purchases_path, params: purchase_params
      purchase = FuelPurchase.last
      expect(response).to redirect_to(fuel_purchase_path(purchase))
      expect(tank.reload.current_stock_litres).to eq(5_000)
    end

    it "cannot record a purchase into another station's tank" do
      post fuel_purchases_path, params: purchase_params(other_tank.id)
      expect(response).to redirect_to(root_path)
      expect(other_tank.reload.current_stock_litres).to eq(0)
    end

    it "shows errors for an overfill" do
      post fuel_purchases_path, params: purchase_params(tank.id, received_litres: 20_001, invoice_litres: 20_001)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.body).to include("overfill")
    end

    it "lists only its station's purchases" do
      create(:fuel_purchase, tank: other_tank, invoice_number: "FAR-AWAY")
      get fuel_purchases_path
      expect(response.body).not_to include("FAR-AWAY")
    end

    context "with a saved purchase" do
      let!(:purchase) { create(:fuel_purchase, tank: tank) }

      it "cannot edit or delete without permission" do
        patch fuel_purchase_path(purchase), params: purchase_params(tank.id, notes: "changed")
        expect(response).to redirect_to(root_path)
        delete fuel_purchase_path(purchase)
        expect(FuelPurchase.exists?(purchase.id)).to be true
      end

      it "can edit when the admin granted permission" do
        manager.update!(can_modify_records: true)
        patch fuel_purchase_path(purchase), params: { fuel_purchase: { notes: "changed" } }
        expect(purchase.reload.notes).to eq("changed")
      end

      it "cannot move a purchase to another station's tank even with permission" do
        manager.update!(can_modify_records: true)
        patch fuel_purchase_path(purchase), params: { fuel_purchase: { tank_id: other_tank.id } }
        expect(purchase.reload.tank).to eq(tank)
      end
    end
  end

  context "as admin" do
    before { sign_in(create(:user, :admin, company: company)) }

    it "records purchases for any station" do
      post fuel_purchases_path, params: purchase_params(other_tank.id)
      expect(other_tank.reload.current_stock_litres).to eq(5_000)
    end

    it "deletes a purchase and reduces stock" do
      post fuel_purchases_path, params: purchase_params
      delete fuel_purchase_path(FuelPurchase.last)
      expect(tank.reload.current_stock_litres).to eq(0)
    end
  end

  context "as attendant" do
    before { sign_in(create(:user, :attendant, station: station)) }

    it "cannot record or view purchases" do
      post fuel_purchases_path, params: purchase_params
      expect(FuelPurchase.count).to eq(0)
      get fuel_purchases_path
      expect(response).to redirect_to(root_path)
    end
  end

  context "as super admin" do
    before { sign_in(create(:user, :super_admin)) }

    it "can view but not record purchases" do
      get fuel_purchases_path
      expect(response).to have_http_status(:ok)
      post fuel_purchases_path, params: purchase_params
      expect(FuelPurchase.count).to eq(0)
    end
  end
end
