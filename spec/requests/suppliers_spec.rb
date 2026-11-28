require "rails_helper"

RSpec.describe "Suppliers and supplier payments" do
  let(:company) { create(:company) }
  let(:station) { create(:station, company: company) }
  let!(:supplier) { create(:supplier, company: company, name: "PSO") }
  let(:payment_params) { { supplier_payment: { amount: 50_000, paid_on: Time.zone.today.iso8601, bank_reference: "TRX-1" } } }

  context "as admin" do
    before { sign_in(create(:user, :admin, company: company)) }

    it "records a supplier payment" do
      post supplier_supplier_payments_path(supplier), params: payment_params
      expect(supplier.supplier_payments.sum(:amount)).to eq(50_000)
    end

    it "does not see another company's suppliers" do
      create(:supplier, name: "Foreign Oil")
      get suppliers_path
      expect(response.body).to include("PSO")
      expect(response.body).not_to include("Foreign Oil")
    end
  end

  context "as manager" do
    before { sign_in(create(:user, :manager, station: station)) }

    it "sees suppliers and balances" do
      get supplier_path(supplier)
      expect(response).to have_http_status(:ok)
    end

    it "can add a supplier but not edit one" do
      post suppliers_path, params: { supplier: { name: "Shell" } }
      expect(Supplier.find_by(name: "Shell")).to be_present
      patch supplier_path(supplier), params: { supplier: { name: "Renamed" } }
      expect(supplier.reload.name).to eq("PSO")
    end

    it "cannot record supplier payments" do
      post supplier_supplier_payments_path(supplier), params: payment_params
      expect(response).to redirect_to(root_path)
      expect(SupplierPayment.count).to eq(0)
    end
  end
end
