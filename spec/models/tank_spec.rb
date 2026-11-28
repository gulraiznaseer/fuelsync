require "rails_helper"

RSpec.describe Tank do
  subject { build(:tank) }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to belong_to(:fuel_type) }
  it { is_expected.to have_many(:fuel_purchases).dependent(:restrict_with_error) }
  it { is_expected.to have_many(:tank_readings).dependent(:restrict_with_error) }
  it { is_expected.to have_many(:stock_movements).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:label) }
  it { is_expected.to validate_numericality_of(:capacity_litres).is_greater_than(0) }

  it "defaults stock to zero" do
    expect(Tank.new.current_stock_litres).to eq(0)
  end

  it "stores litres as exact decimals" do
    tank = create(:tank, capacity_litres: "10000.125")
    expect(tank.reload.capacity_litres).to eq(BigDecimal("10000.125"))
  end

  it "requires a unique label per station" do
    tank = create(:tank, label: "T1")
    expect(build(:tank, station: tank.station, label: "t1")).not_to be_valid
    expect(build(:tank, label: "T1")).to be_valid
  end

  it "takes its company from the station" do
    station = create(:station)
    expect(create(:tank, station: station).company).to eq(station.company)
  end

  it "cannot shrink capacity below current stock" do
    tank = create(:tank, stock: 5_000)
    tank.capacity_litres = 4_000
    expect(tank).not_to be_valid
  end

  describe "#low_stock?" do
    it "is true under the company's low-stock percent (default 20%)" do
      expect(create(:tank, capacity_litres: 10_000, stock: 1_999)).to be_low_stock
      expect(create(:tank, capacity_litres: 10_000, stock: 2_000)).not_to be_low_stock
    end

    it "uses the company setting" do
      tank = create(:tank, capacity_litres: 10_000, stock: 2_500)
      create(:setting, company: tank.company, key: "low_stock_percent", value: "30")
      expect(tank).to be_low_stock
    end
  end

  describe "#apply_movement!" do
    let(:tank) { create(:tank, capacity_litres: 10_000, stock: 1_000) }

    it "changes stock and writes a ledger row" do
      movement = tank.apply_movement!(500, kind: "purchase")
      expect(tank.reload.current_stock_litres).to eq(1_500)
      expect(movement).to have_attributes(quantity_litres: 500, balance_after_litres: 1_500, kind: "purchase")
    end

    it "refuses to go below zero" do
      expect { tank.apply_movement!(-1_000.001, kind: "sale") }.to raise_error(Tank::StockError, /Not enough stock/)
      expect(tank.reload.current_stock_litres).to eq(1_000)
    end

    it "refuses to overfill" do
      expect { tank.apply_movement!(9_000.001, kind: "purchase") }.to raise_error(Tank::StockError, /overfill/)
    end
  end

  it "has database checks on stock" do
    tank = create(:tank, capacity_litres: 100)
    expect { tank.update_column(:current_stock_litres, -1) }.to raise_error(ActiveRecord::StatementInvalid, /tanks_stock_not_negative/)
  end
end
