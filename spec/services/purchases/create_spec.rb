require "rails_helper"

RSpec.describe Purchases::Create do
  let(:tank) { create(:tank, capacity_litres: 10_000, stock: 2_000) }
  let(:supplier) { create(:supplier, company: tank.company) }
  let(:user) { create(:user, :manager, station: tank.station) }
  let(:attributes) do
    { tank_id: tank.id, supplier_id: supplier.id, invoice_number: "INV-1", invoice_litres: 5_000,
      received_litres: 4_980, rate_per_litre: 260, purchased_on: Time.zone.today }
  end

  def call(attrs = attributes)
    described_class.call(purchase: described_class.build(attrs), user: user)
  end

  it "saves the purchase with total = invoice litres × rate" do
    result = call
    expect(result).to be_success
    expect(result.record).to be_persisted.and have_attributes(total_amount: 1_300_000, station: tank.station, created_by: user)
  end

  it "adds received litres to the tank" do
    expect { call }.to change { tank.reload.current_stock_litres }.from(2_000).to(6_980)
  end

  it "writes a purchase ledger entry" do
    call
    movement = tank.stock_movements.last
    expect(movement).to have_attributes(kind: "purchase", quantity_litres: 4_980, balance_after_litres: 6_980)
    expect(movement.source).to be_a(FuelPurchase)
  end

  it "blocks a delivery that would overfill the tank and saves nothing" do
    result = call(attributes.merge(received_litres: 8_001))
    expect(result).to be_failure
    expect(result.errors.join).to include("overfill")
    expect(FuelPurchase.count).to eq(0)
    expect(tank.reload.current_stock_litres).to eq(2_000)
  end

  it "fails on invalid input without touching stock" do
    result = call(attributes.merge(rate_per_litre: 0))
    expect(result).to be_failure
    expect(tank.reload.current_stock_litres).to eq(2_000)
  end

  it "rejects a duplicate invoice number for the station" do
    call
    result = call(attributes.merge(received_litres: 100))
    expect(result).to be_failure
    expect(tank.reload.current_stock_litres).to eq(6_980)
  end

  describe "concurrent deliveries", :concurrency do
    it "never overfills: only the deliveries that fit succeed" do
      tank = create(:tank, capacity_litres: 10_000, stock: 0)
      supplier = create(:supplier, company: tank.company)
      user = create(:user, :manager, station: tank.station)

      results = run_in_parallel(4) do |i|
        attrs = { tank_id: tank.id, supplier_id: supplier.id, invoice_number: "C-#{i}", invoice_litres: 3_000,
                  received_litres: 3_000, rate_per_litre: 260, purchased_on: Time.zone.today }
        described_class.call(purchase: described_class.build(attrs), user: user)
      end

      expect(results.count(&:success?)).to eq(3)
      expect(tank.reload.current_stock_litres).to eq(9_000)
      expect(tank.stock_movements.sum(:quantity_litres)).to eq(9_000)
    end
  end
end
