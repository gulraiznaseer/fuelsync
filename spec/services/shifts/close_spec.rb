require "rails_helper"

RSpec.describe Shifts::Close do
  let(:forecourt) { build_forecourt(stock: 10_000, price: 250) }
  let(:shift) { open_shift(forecourt) }
  let(:readings) { shift.nozzle_readings.order(:id).to_a }
  let(:customer) { create(:customer, station: forecourt.station) }

  # N1 sells 100 L, N2 sells 60 L → 160 L × 250 = 40,000
  let(:closing_meters) { { readings[0].id => "1100", readings[1].id => "1060" } }

  def close(cash:, meters: closing_meters)
    described_class.call(shift: shift, closing_meters: meters, cash_submitted: cash, user: forecourt.attendant)
  end

  def record(attrs)
    Sales::Record.call(shift: shift, attributes: attrs, user: forecourt.attendant)
  end

  it "closes the shift and reduces stock by the metered litres" do
    result = close(cash: 40_000)
    expect(result).to be_success
    expect(shift.reload).to be_closed
    expect(forecourt.tank.reload.current_stock_litres).to eq(9_840)
    expect(forecourt.tank.stock_movements.where(kind: "sale").sum(:quantity_litres)).to eq(-160)
  end

  it "does not reduce stock again for credit or card sales" do
    record(nozzle_id: readings[0].nozzle_id, payment_method: "credit", customer_id: customer.id, litres: "30")
    close(cash: 32_500)
    expect(forecourt.tank.reload.current_stock_litres).to eq(9_840)
  end

  it "computes expected cash = meter amount − credit − card" do
    machine = create(:card_machine, station: forecourt.station)
    record(nozzle_id: readings[0].nozzle_id, payment_method: "credit", customer_id: customer.id, litres: "20") # 5,000
    record(nozzle_id: readings[1].nozzle_id, payment_method: "card", card_machine_id: machine.id, invoice_number: "1", batch_number: "1", amount: "2500")
    close(cash: 32_500)

    expect(shift.reload).to have_attributes(meter_litres: 160, meter_amount: 40_000, credit_amount: 5_000,
                                            card_amount: 2_500, expected_cash: 32_500, cash_difference: 0)
    expect(StaffDue.count).to eq(0)
  end

  it "records a cash shortage as a due against the attendant" do
    close(cash: 39_400)
    due = StaffDue.last
    expect(shift.reload.cash_difference).to eq(-600)
    expect(due).to have_attributes(user: forecourt.attendant, amount: 600, status: "open", shift: shift)
  end

  it "records an excess without a due (attendant keeps it)" do
    close(cash: 40_300)
    expect(shift.reload.cash_difference).to eq(300)
    expect(StaffDue.count).to eq(0)
  end

  it "puts tank-return litres back into stock" do
    tank_return = Customer.tank_return_for(forecourt.station)
    record(nozzle_id: readings[0].nozzle_id, payment_method: "credit", customer_id: tank_return.id, litres: "10")
    close(cash: 37_500)
    expect(forecourt.tank.reload.current_stock_litres).to eq(9_850)
    expect(forecourt.tank.stock_movements.find_by(kind: "tank_return").quantity_litres).to eq(10)
  end

  it "requires a closing meter for every nozzle" do
    result = close(cash: 0, meters: { readings[0].id => "1100" })
    expect(result).to be_failure
    expect(result.errors.join).to include("Closing meter is missing")
    expect(shift.reload).to be_open
  end

  it "requires closing >= opening" do
    result = close(cash: 0, meters: { readings[0].id => "999", readings[1].id => "1000" })
    expect(result).to be_failure
    expect(result.errors.join).to include("at least the opening meter")
  end

  it "requires the cash handed over" do
    expect(close(cash: "")).to be_failure
  end

  it "blocks closing when stock is insufficient and changes nothing" do
    forecourt.tank.update_column(:current_stock_litres, 100)
    result = close(cash: 40_000)
    expect(result).to be_failure
    expect(result.errors.join).to include("Not enough stock")
    expect(shift.reload).to be_open
    expect(readings.map { |r| r.reload.closing_meter }).to all(be_nil)
    expect(forecourt.tank.reload.current_stock_litres).to eq(100)
  end

  it "cannot close twice" do
    close(cash: 40_000)
    expect(close(cash: 40_000)).to be_failure
    expect(forecourt.tank.reload.current_stock_litres).to eq(9_840)
  end

  it "flags when recorded litres exceed metered litres" do
    record(nozzle_id: readings[1].nozzle_id, payment_method: "credit", customer_id: customer.id, litres: "70")
    close(cash: 22_500)
    expect(shift.reload.reconciliation).to be_flagged
  end

  describe "concurrent closes on the same tank", :concurrency do
    it "never drives stock below zero" do
      forecourt = build_forecourt(stock: 150, price: 250, nozzles: 2)
      other_attendant = create(:user, :attendant, station: forecourt.station)
      shift_a = open_shift(forecourt, nozzles: [ forecourt.nozzles[0] ])
      shift_b = open_shift(forecourt, user: other_attendant, nozzles: [ forecourt.nozzles[1] ])

      results = run_in_parallel(2) do |i|
        shift = [ shift_a, shift_b ][i]
        reading = shift.nozzle_readings.first
        described_class.call(shift: Shift.find(shift.id), closing_meters: { reading.id => "1100" }, cash_submitted: 25_000, user: shift.user)
      end

      expect(results.count(&:success?)).to eq(1)
      expect(forecourt.tank.reload.current_stock_litres).to eq(50)
    end
  end
end
