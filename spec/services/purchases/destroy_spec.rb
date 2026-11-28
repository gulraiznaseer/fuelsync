require "rails_helper"

RSpec.describe Purchases::Destroy do
  let(:tank) { create(:tank, capacity_litres: 10_000) }
  let(:user) { create(:user, :admin, company: tank.company) }
  let!(:purchase) do
    Purchases::Create.call(purchase: Purchases::Create.build(
      invoice_litres: 4_000, rate_per_litre: 260, purchased_on: Time.zone.today,
      tank_id: tank.id, supplier_id: create(:supplier, company: tank.company).id, received_litres: 4_000
    ), user: user).record
  end

  it "removes the purchase and its litres from stock" do
    result = described_class.call(purchase: purchase, user: user)
    expect(result).to be_success
    expect(FuelPurchase.exists?(purchase.id)).to be false
    expect(tank.reload.current_stock_litres).to eq(0)
    expect(tank.stock_movements.last).to have_attributes(kind: "correction", quantity_litres: -4_000)
  end

  it "is blocked when the fuel has already been sold" do
    tank.lock!
    tank.apply_movement!(-1_000, kind: "sale")
    result = described_class.call(purchase: purchase, user: user)
    expect(result).to be_failure
    expect(result.errors.join).to include("Not enough stock")
    expect(FuelPurchase.exists?(purchase.id)).to be true
  end
end
