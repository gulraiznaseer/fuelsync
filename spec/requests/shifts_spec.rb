require "rails_helper"

RSpec.describe "Shifts and sales" do
  let(:forecourt) { build_forecourt(price: 250) }
  let(:attendant) { forecourt.attendant }
  let(:other_attendant) { create(:user, :attendant, station: forecourt.station) }
  let(:customer) { create(:customer, station: forecourt.station) }

  def open_params(user_id: nil, nozzles: forecourt.nozzles)
    { client_uuid: SecureRandom.uuid, nozzle_ids: nozzles.map(&:id), user_id: user_id }.compact
  end

  context "as attendant" do
    before { sign_in(attendant) }

    it "opens its own shift" do
      post shifts_path, params: open_params(user_id: other_attendant.id)
      shift = Shift.last
      expect(response).to redirect_to(shift_path(shift))
      expect(shift.user).to eq(attendant) # user_id param ignored
    end

    it "records a credit sale in its open shift" do
      shift = open_shift(forecourt)
      post shift_sales_path(shift), params: { sale: { nozzle_id: forecourt.nozzles.first.id, payment_method: "credit", customer_id: customer.id, litres: "10", client_uuid: SecureRandom.uuid } }
      expect(shift.sales.sum(:amount)).to eq(2_500)
    end

    it "records a tank return" do
      shift = open_shift(forecourt)
      post shift_sales_path(shift), params: { tank_return: "1", sale: { nozzle_id: forecourt.nozzles.first.id, litres: "5" } }
      expect(shift.sales.last).to be_tank_return
    end

    it "closes its shift with a reconciliation" do
      shift = open_shift(forecourt)
      meters = shift.nozzle_readings.to_h { |r| [ r.id, "1010" ] } # 20 L × 250 = 5,000
      post close_shift_path(shift), params: { closing_meters: meters, cash_submitted: "4900" }
      expect(response).to redirect_to(shift_path(shift))
      expect(flash[:notice]).to include("short")
      expect(shift.reload.cash_difference).to eq(-100)
    end

    it "cannot see or touch another attendant's shift" do
      shift = open_shift(forecourt, user: other_attendant)
      get shift_path(shift)
      expect(response).to redirect_to(root_path)
      post shift_sales_path(shift), params: { sale: { nozzle_id: forecourt.nozzles.first.id, payment_method: "credit", customer_id: customer.id, litres: "10" } }
      expect(shift.sales.count).to eq(0)
      post close_shift_path(shift), params: { closing_meters: {}, cash_submitted: "0" }
      expect(shift.reload).to be_open
    end

    it "cannot edit a sale without permission" do
      shift = open_shift(forecourt)
      sale = Sales::Record.call(shift: shift, attributes: { nozzle_id: forecourt.nozzles.first.id, payment_method: "credit", customer_id: customer.id, litres: "10" }, user: attendant).record
      patch sale_path(sale), params: { sale: { litres: "1" } }
      expect(sale.reload.litres).to eq(10)
    end

    it "cannot manage prices, nozzles, customers or payments" do
      post fuel_prices_path, params: { fuel_price: { fuel_type_id: forecourt.fuel_type.id, price_per_litre: 1, effective_from: Date.tomorrow } }
      post nozzles_path, params: { nozzle: { label: "X", tank_id: forecourt.tank.id } }
      post customers_path, params: { customer: { name: "X" } }
      post customer_payments_path(customer), params: { payment: { amount: 1, paid_on: Date.today, payment_method: "cash" } }
      expect([ FuelPrice.where(price_per_litre: 1).count, Nozzle.where(label: "X").count, Customer.where(name: "X").count, Payment.count ]).to all(eq(0))
    end
  end

  context "as manager" do
    before { sign_in(forecourt.manager) }

    it "opens a shift for an attendant" do
      post shifts_path, params: open_params(user_id: attendant.id)
      expect(Shift.last).to have_attributes(user: attendant, opened_by: forecourt.manager)
    end

    it "cannot open a shift for another station's attendant" do
      outsider = create(:user, :attendant)
      post shifts_path, params: open_params(user_id: outsider.id)
      expect(Shift.count).to eq(0)
    end

    it "closes an attendant's shift" do
      shift = open_shift(forecourt)
      post close_shift_path(shift), params: { closing_meters: shift.nozzle_readings.to_h { |r| [ r.id, "1000" ] }, cash_submitted: "0" }
      expect(shift.reload).to be_closed
    end

    it "does not see shifts of another station" do
      other = build_forecourt
      foreign = open_shift(other)
      get shift_path(foreign)
      expect(response).to have_http_status(:not_found).or redirect_to(root_path)
    end

    it "settles a staff due" do
      due = create(:staff_due, station: forecourt.station, user: attendant)
      patch settle_staff_due_path(due, status: "deducted")
      expect(due.reload).to be_deducted
    end

    it "sets a future price but cannot edit a price already in effect" do
      post fuel_prices_path, params: { fuel_price: { fuel_type_id: forecourt.fuel_type.id, price_per_litre: "270", effective_from: Time.zone.tomorrow.iso8601 } }
      expect(FuelPrice.find_by(price_per_litre: 270)).to be_present

      current = FuelPrice.find_by(price_per_litre: 250)
      patch fuel_price_path(current), params: { fuel_price: { price_per_litre: "1" } }
      expect(current.reload.price_per_litre).to eq(250)
    end

    it "records a customer payment" do
      post customer_payments_path(customer), params: { payment: { amount: "2000", paid_on: Time.zone.today.iso8601, payment_method: "online", client_uuid: SecureRandom.uuid } }
      expect(customer.payments.sum(:amount)).to eq(2_000)
    end
  end

  context "as admin" do
    let(:admin) { create(:user, :admin, company: forecourt.station.company) }

    before { sign_in(admin) }

    it "edits a sale on a closed shift and totals are recalculated" do
      shift = open_shift(forecourt)
      sale = Sales::Record.call(shift: shift, attributes: { nozzle_id: forecourt.nozzles.first.id, payment_method: "credit", customer_id: customer.id, litres: "4" }, user: attendant).record
      Shifts::Close.call(shift: shift, closing_meters: shift.nozzle_readings.to_h { |r| [ r.id, "1002" ] }, cash_submitted: "0", user: attendant)

      patch sale_path(sale), params: { sale: { litres: "2" } }
      expect(shift.reload.credit_amount).to eq(500)
    end
  end
end
