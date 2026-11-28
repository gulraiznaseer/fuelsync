require "rails_helper"

RSpec.describe TankReadings::Record do
  let(:tank) { create(:tank, capacity_litres: 10_000, stock: 5_000) }
  let(:user) { create(:user, :manager, station: tank.station) }

  def call(dip)
    described_class.call(reading: TankReading.new(tank_id: tank.id, dip_litres: dip), user: user)
  end

  it "stores the system stock as book litres and sets stock to the dip" do
    result = call(4_950)
    expect(result).to be_success
    expect(result.record).to have_attributes(book_litres: 5_000, dip_litres: 4_950, variance_litres: -50, recorded_by: user)
    expect(tank.reload.current_stock_litres).to eq(4_950)
  end

  it "posts the variance as a dip adjustment" do
    call(5_020)
    expect(tank.stock_movements.last).to have_attributes(kind: "dip_adjustment", quantity_litres: 20, balance_after_litres: 5_020)
  end

  it "writes no ledger entry when there is no variance" do
    expect { call(5_000) }.not_to change(StockMovement, :count)
  end

  it "rejects a dip above capacity" do
    result = call(10_001)
    expect(result).to be_failure
    expect(tank.reload.current_stock_litres).to eq(5_000)
  end

  it "rejects a negative dip" do
    expect(call(-1)).to be_failure
  end

  describe "concurrent with a delivery", :concurrency do
    it "keeps the ledger consistent with the tank balance" do
      tank = create(:tank, capacity_litres: 20_000, stock: 5_000)
      user = create(:user, :manager, station: tank.station)
      supplier = create(:supplier, company: tank.company)

      run_in_parallel(2) do |i|
        if i.zero?
          described_class.call(reading: TankReading.new(tank_id: tank.id, dip_litres: 4_900), user: user)
        else
          attrs = { tank_id: tank.id, supplier_id: supplier.id, invoice_litres: 1_000, received_litres: 1_000,
                    rate_per_litre: 250, purchased_on: Time.zone.today }
          Purchases::Create.call(purchase: Purchases::Create.build(attrs), user: user)
        end
      end

      tank.reload
      expect(tank.current_stock_litres).to eq(tank.stock_movements.sum(:quantity_litres) + 5_000)
      expect(tank.stock_movements.recent_first.first.balance_after_litres).to eq(tank.current_stock_litres)
    end
  end
end
