require "rails_helper"

RSpec.describe Sales::Record do
  let(:forecourt) { build_forecourt(price: 250) }
  let!(:shift) { open_shift(forecourt) }
  let(:nozzle) { forecourt.nozzles.first }
  let(:customer) { create(:customer, station: forecourt.station) }

  def call(attrs)
    described_class.call(shift: shift, attributes: attrs, user: forecourt.attendant)
  end

  it "records a credit sale by litres using the shift price" do
    result = call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, litres: "20")
    expect(result).to be_success
    expect(result.record).to have_attributes(litres: 20, rate_per_litre: 250, amount: 5_000, payment_method: "credit")
  end

  it "records a credit sale by amount (litres calculated)" do
    result = call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, amount: "1000")
    expect(result.record).to have_attributes(amount: 1_000, litres: 4)
  end

  it "rounds litres and amount to 2 decimals" do
    result = call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, amount: "1001")
    expect(result.record.litres).to eq(BigDecimal("4.0"))
    result = call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, amount: "999")
    expect(result.record.litres).to eq(BigDecimal("4.0")) # 3.996 → 4.00
  end

  it "keeps the shift price even if the price changes later" do
    FuelPrice.where(station: forecourt.station).update_all(price_per_litre: 999)
    result = call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, litres: "1")
    expect(result.record.rate_per_litre).to eq(250)
  end

  it "requires a customer for credit sales" do
    expect(call(nozzle_id: nozzle.id, payment_method: "credit", litres: "1")).to be_failure
  end

  it "has no credit limit" do
    result = call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, litres: "9000")
    expect(result).to be_success
  end

  it "records a card sale and blocks a duplicate slip" do
    machine = create(:card_machine, station: forecourt.station)
    attrs = { nozzle_id: nozzle.id, payment_method: "card", card_machine_id: machine.id, invoice_number: "101", batch_number: "7", amount: "5000" }
    expect(call(attrs)).to be_success
    duplicate = call(attrs)
    expect(duplicate).to be_failure
    expect(duplicate.errors.join).to include("already recorded")
  end

  it "does not change stock (stock moves at shift close)" do
    expect { call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, litres: "20") }
      .not_to change { forecourt.tank.reload.current_stock_litres }
  end

  it "requires litres or amount" do
    expect(call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id)).to be_failure
  end

  it "rejects a nozzle not in the shift" do
    other = create(:nozzle, station: forecourt.station, tank: forecourt.tank)
    expect(call(nozzle_id: other.id, payment_method: "credit", customer_id: customer.id, litres: "1")).to be_failure
  end

  it "rejects sales on a closed shift" do
    Shifts::Close.call(shift: shift, closing_meters: shift.nozzle_readings.to_h { |r| [ r.id, r.opening_meter ] }, cash_submitted: 0, user: forecourt.attendant)
    expect(call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, litres: "1")).to be_failure
  end

  it "is idempotent on client_uuid" do
    uuid = SecureRandom.uuid
    2.times { call(nozzle_id: nozzle.id, payment_method: "credit", customer_id: customer.id, litres: "5", client_uuid: uuid) }
    expect(Sale.count).to eq(1)
  end
end
