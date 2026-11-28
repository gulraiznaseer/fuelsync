require "rails_helper"

RSpec.describe Tanks::Create do
  let(:station) { create(:station) }
  let(:user) { create(:user, :admin, company: station.company) }
  let(:tank) { Tank.new(station: station, fuel_type: create(:fuel_type), label: "T1", capacity_litres: 10_000) }

  it "creates an empty tank" do
    result = described_class.call(tank: tank, opening_stock: "", user: user)
    expect(result).to be_success
    expect(tank.reload.current_stock_litres).to eq(0)
    expect(tank.stock_movements).to be_empty
  end

  it "records opening stock in the ledger" do
    described_class.call(tank: tank, opening_stock: "3500.5", opening_cost: "258", user: user)
    expect(tank.reload.current_stock_litres).to eq(BigDecimal("3500.5"))
    expect(tank.stock_movements.last).to have_attributes(kind: "opening", quantity_litres: BigDecimal("3500.5"), unit_cost: 258)
  end

  it "requires a cost for opening stock" do
    result = described_class.call(tank: tank, opening_stock: "100", user: user)
    expect(result).to be_failure
    expect(result.errors.join).to include("cost per litre")
  end

  it "rejects opening stock above capacity and saves nothing" do
    result = described_class.call(tank: tank, opening_stock: "10001", opening_cost: "250", user: user)
    expect(result).to be_failure
    expect(Tank.count).to eq(0)
  end

  it "rejects negative opening stock" do
    expect(described_class.call(tank: tank, opening_stock: "-5", user: user)).to be_failure
  end
end
