require "rails_helper"

RSpec.describe CreditBalancesReport do
  let(:reading) { create(:nozzle_reading, rate_per_litre: 100) }
  let(:station) { reading.shift.station }
  let(:customer) { create(:customer, station: station, name: "Owes") }

  it "computes balances as of a date and hides zero balances" do
    create(:sale, reading: reading, customer: customer, litres: 50, occurred_at: 3.days.ago) # 5,000
    create(:sale, reading: reading, customer: customer, litres: 10, occurred_at: Time.current) # 1,000 (after as_of)
    create(:payment, customer: customer, amount: 2_000, paid_on: 2.days.ago)
    create(:customer, station: station, name: "Settled")
    Customer.tank_return_for(station)

    report = described_class.new(stations: Station.all, as_of: 1.day.ago.to_date)
    expect(report.rows.map { |r| r.customer.name }).to eq([ "Owes" ])
    expect(report.rows.first.balance).to eq(3_000)
    expect(described_class.new(stations: Station.all, as_of: Time.zone.today, include_zero: true).rows.size).to eq(2)
  end
end

RSpec.describe SupplierBalancesReport do
  it "computes what is owed per supplier as of a date" do
    purchase = create(:fuel_purchase, invoice_litres: 1_000, rate_per_litre: 200, freight_amount: 1_000, purchased_on: 5.days.ago.to_date)
    create(:supplier_payment, supplier: purchase.supplier, amount: 50_000, paid_on: 1.day.ago.to_date)

    ActsAsTenant.with_tenant(purchase.company) do
      expect(described_class.new(as_of: 2.days.ago.to_date).rows.first.balance).to eq(201_000)
      expect(described_class.new(as_of: Time.zone.today).total_balance).to eq(151_000)
    end
  end
end
