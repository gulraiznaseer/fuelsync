require "rails_helper"

RSpec.describe DailySalesReport do
  let(:forecourt) { build_forecourt(stock: 10_000, price: 250, nozzles: 1) }
  let(:customer) { create(:customer, station: forecourt.station) }
  let(:machine) { create(:card_machine, station: forecourt.station) }

  def run_shift(closing:, cash:, credit_litres: nil, card_amount: nil)
    shift = open_shift(forecourt)
    reading = shift.nozzle_readings.first
    record = ->(attrs) { Sales::Record.call(shift: shift, attributes: attrs.merge(nozzle_id: reading.nozzle_id), user: forecourt.attendant) }
    record.call(payment_method: "credit", customer_id: customer.id, litres: credit_litres) if credit_litres
    record.call(payment_method: "card", card_machine_id: machine.id, invoice_number: SecureRandom.hex(3), batch_number: "1", amount: card_amount) if card_amount
    Shifts::Close.call(shift: shift, closing_meters: { reading.id => closing }, cash_submitted: cash, user: forecourt.attendant)
    shift
  end

  it "sums closed shifts per day and fuel" do
    run_shift(closing: "1100", cash: 20_000, credit_litres: "10", card_amount: "2500") # 100 L, 25,000
    run_shift(closing: "1150", cash: 12_500)                                            # 50 L, 12,500

    report = described_class.new(stations: Station.all, from: Time.zone.today, to: Time.zone.today)
    row = report.rows.sole
    expect(row).to have_attributes(litres: 150, amount: 37_500, credit: 2_500, card: 2_500)
    expect(row.expected_cash).to eq(32_500)
    expect(report.by_fuel_type[forecourt.fuel_type.name]).to eq(litres: 150, amount: 37_500)
  end

  it "ignores open shifts and other stations" do
    open_shift(forecourt)
    other = build_forecourt
    report = described_class.new(stations: Station.where(id: other.station.id), from: Time.zone.today, to: Time.zone.today)
    expect(report.rows).to be_empty
  end

  it "exports CSV" do
    run_shift(closing: "1100", cash: 25_000)
    csv = described_class.new(stations: Station.all, from: Time.zone.today, to: Time.zone.today).to_csv
    expect(csv.lines.first).to include("Date,Fuel,Litres")
    expect(csv).to include("100.00,25000.00")
  end
end
