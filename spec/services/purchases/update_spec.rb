require "rails_helper"

RSpec.describe Purchases::Update do
  let(:tank) { create(:tank, capacity_litres: 10_000) }
  let(:user) { create(:user, :admin, company: tank.company) }
  let!(:purchase) do
    Purchases::Create.call(purchase: Purchases::Create.build(
      invoice_litres: 4_000, rate_per_litre: 260, purchased_on: Time.zone.today,
      tank_id: tank.id, supplier_id: create(:supplier, company: tank.company).id, received_litres: 4_000
    ), user: user).record
  end

  it "adjusts stock by the change in received litres" do
    result = described_class.call(purchase: purchase, attributes: { received_litres: 3_900 }, user: user)
    expect(result).to be_success
    expect(tank.reload.current_stock_litres).to eq(3_900)
    expect(tank.stock_movements.last).to have_attributes(kind: "correction", quantity_litres: -100)
  end

  it "recalculates the total" do
    described_class.call(purchase: purchase, attributes: { rate_per_litre: 300 }, user: user)
    expect(purchase.reload.total_amount).to eq(1_200_000)
  end

  it "moves stock between tanks when the tank changes" do
    other = create(:tank, station: tank.station, fuel_type: tank.fuel_type, capacity_litres: 10_000)
    described_class.call(purchase: purchase, attributes: { tank_id: other.id }, user: user)
    expect(tank.reload.current_stock_litres).to eq(0)
    expect(other.reload.current_stock_litres).to eq(4_000)
  end

  it "fails if the reduction would make stock negative (fuel already sold)" do
    tank.lock!
    tank.apply_movement!(-3_500, kind: "sale")
    result = described_class.call(purchase: purchase, attributes: { received_litres: 1_000 }, user: user)
    expect(result).to be_failure
    expect(purchase.reload.received_litres).to eq(4_000)
    expect(tank.reload.current_stock_litres).to eq(500)
  end

  it "does not touch stock when only notes change" do
    expect { described_class.call(purchase: purchase, attributes: { notes: "late tanker" }, user: user) }
      .not_to change(StockMovement, :count)
  end
end
