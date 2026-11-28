require "rails_helper"

RSpec.describe ProfitReport do
  # Tank: 10,000 L opening at cost 240; selling price 250.
  let(:forecourt) { build_forecourt(stock: 0, price: 250, nozzles: 1) }
  let(:admin) { create(:user, :admin, company: forecourt.station.company) }

  before do
    forecourt.tank.lock!
    forecourt.tank.apply_movement!(10_000, kind: "opening", unit_cost: 240, occurred_at: 2.days.ago)
  end

  def run_shift(litres:, cash: nil, tank_return: nil)
    shift = open_shift(forecourt)
    reading = shift.nozzle_readings.first
    if tank_return
      Sales::Record.call(shift: shift, user: forecourt.attendant, attributes: { nozzle_id: reading.nozzle_id, payment_method: "credit",
                                                                                customer_id: Customer.tank_return_for(forecourt.station).id, litres: tank_return })
    end
    Shifts::Close.call(shift: shift, closing_meters: { reading.id => (reading.opening_meter + litres).to_s },
                       cash_submitted: cash || (litres * 250), user: forecourt.attendant)
  end

  def report
    described_class.new(stations: Station.where(id: forecourt.station.id), from: Time.zone.today, to: Time.zone.today)
  end

  it "computes revenue, cost, gross and net profit" do
    run_shift(litres: 1_000) # revenue 250,000, cost 240,000
    create(:expense, station: forecourt.station, amount: 3_000)

    row = report.rows.sole
    fuel = row.fuel_rows.sole
    expect(fuel).to have_attributes(litres: 1_000, revenue: 250_000, cost: 240_000)
    expect(fuel.gross_profit).to eq(10_000)
    expect(fuel.margin_per_litre).to eq(10)
    expect(row.expenses).to eq(3_000)
    expect(row.net_profit).to eq(7_000)
  end

  it "excludes tank returns from revenue and cost" do
    run_shift(litres: 1_000, tank_return: 10, cash: 247_500)
    fuel = report.rows.sole.fuel_rows.sole
    expect(fuel).to have_attributes(litres: 990, revenue: 247_500, cost: 237_600)
  end

  it "includes dip losses at average cost" do
    run_shift(litres: 1_000)
    TankReadings::Record.call(reading: TankReading.new(tank: forecourt.tank.reload, dip_litres: 8_980), user: admin) # 20 L short
    expect(report.rows.sole.stock_variance).to eq(-4_800)
    expect(report.rows.sole.net_profit).to eq(10_000 - 4_800)
  end

  it "exports CSV with a net profit line" do
    run_shift(litres: 100)
    expect(report.to_csv).to include("NET PROFIT")
  end
end
