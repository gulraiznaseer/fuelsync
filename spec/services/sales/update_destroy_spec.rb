require "rails_helper"

RSpec.describe "Sales::Update and Sales::Destroy" do
  let(:forecourt) { build_forecourt(stock: 10_000, price: 250) }
  let(:shift) { open_shift(forecourt, nozzles: [ forecourt.nozzles.first ]) }
  let(:reading) { shift.nozzle_readings.first }
  let(:customer) { create(:customer, station: forecourt.station) }
  let(:admin) { create(:user, :admin, company: forecourt.station.company) }
  let!(:sale) do
    Sales::Record.call(shift: shift, attributes: { nozzle_id: reading.nozzle_id, payment_method: "credit", customer_id: customer.id, litres: "20" },
                       user: forecourt.attendant).record
  end

  def close(cash)
    Shifts::Close.call(shift: shift, closing_meters: { reading.id => "1100" }, cash_submitted: cash, user: forecourt.attendant)
  end

  it "recalculates the amount from litres" do
    result = Sales::Update.call(sale: sale, attributes: { litres: "10" }, user: admin)
    expect(result).to be_success
    expect(sale.reload.amount).to eq(2_500)
  end

  context "on a closed shift" do
    before { close(20_000) } # 100 L × 250 = 25,000; credit 5,000 → expected 20,000

    it "re-snapshots totals and creates a shortage due when credit is reduced" do
      Sales::Update.call(sale: sale, attributes: { litres: "10" }, user: admin)
      expect(shift.reload).to have_attributes(credit_amount: 2_500, expected_cash: 22_500, cash_difference: -2_500)
      expect(shift.staff_due.amount).to eq(2_500)
    end

    it "removes the due again when corrected back" do
      Sales::Update.call(sale: sale, attributes: { litres: "10" }, user: admin)
      Sales::Update.call(sale: sale.reload, attributes: { litres: "20" }, user: admin)
      expect(shift.reload.staff_due).to be_nil
    end

    it "is blocked once the due has been settled" do
      Sales::Update.call(sale: sale, attributes: { litres: "10" }, user: admin)
      shift.reload.staff_due.settle!(status: "deducted", by: admin)
      result = Sales::Update.call(sale: sale.reload, attributes: { litres: "15" }, user: admin)
      expect(result).to be_failure
      expect(sale.reload.litres).to eq(10)
    end

    it "deletes a sale and recalculates" do
      Sales::Destroy.call(sale: sale, user: admin)
      expect(shift.reload).to have_attributes(credit_amount: 0, expected_cash: 25_000, cash_difference: -5_000)
    end
  end

  context "tank return on a closed shift" do
    let!(:sale) do
      Sales::Record.call(shift: shift, attributes: { nozzle_id: reading.nozzle_id, payment_method: "credit",
                                                     customer_id: Customer.tank_return_for(forecourt.station).id, litres: "10" },
                         user: forecourt.attendant).record
    end

    before { close(22_500) }

    it "moves stock by the corrected litres" do
      expect(forecourt.tank.reload.current_stock_litres).to eq(9_910)
      Sales::Update.call(sale: sale, attributes: { litres: "15" }, user: admin)
      expect(forecourt.tank.reload.current_stock_litres).to eq(9_915)
    end

    it "takes the returned litres out again when deleted" do
      Sales::Destroy.call(sale: sale, user: admin)
      expect(forecourt.tank.reload.current_stock_litres).to eq(9_900)
    end
  end
end
