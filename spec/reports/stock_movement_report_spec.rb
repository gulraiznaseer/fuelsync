require "rails_helper"

RSpec.describe StockMovementReport do
  let(:tank) { create(:tank, capacity_litres: 20_000) }
  let(:user) { create(:user, :admin, company: tank.company) }

  def move(qty, kind, at)
    tank.lock!
    tank.apply_movement!(qty, kind: kind, occurred_at: at)
  end

  it "shows opening, movements by kind and closing for the period" do
    move(5_000, "opening", 10.days.ago)
    move(3_000, "purchase", 2.days.ago)
    move(-1_200, "sale", 1.day.ago)
    move(20, "tank_return", 1.day.ago)
    move(-30, "dip_adjustment", Time.current)

    row = described_class.new(stations: Station.all, from: 3.days.ago.to_date, to: Time.zone.today).rows.sole
    expect(row).to have_attributes(opening: 5_000, purchases: 3_000, sales: -1_200, tank_returns: 20, dip_variance: -30, closing: 6_790)
    expect(row.closing).to eq(tank.reload.current_stock_litres)
  end

  it "has zero opening for a new tank" do
    move(1_000, "purchase", Time.current)
    row = described_class.new(stations: Station.all, from: Time.zone.today, to: Time.zone.today).rows.sole
    expect(row).to have_attributes(opening: 0, closing: 1_000)
  end
end
