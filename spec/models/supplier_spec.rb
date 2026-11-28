require "rails_helper"

RSpec.describe Supplier do
  subject { build(:supplier) }

  it { is_expected.to belong_to(:company) }
  it { is_expected.to have_many(:fuel_purchases).dependent(:restrict_with_error) }
  it { is_expected.to have_many(:supplier_payments).dependent(:restrict_with_error) }
  it { is_expected.to validate_presence_of(:name) }

  it "requires a unique name within the company" do
    supplier = create(:supplier, name: "PSO")
    expect(build(:supplier, company: supplier.company, name: "pso")).not_to be_valid
    expect(build(:supplier, name: "PSO")).to be_valid
  end

  describe "balance" do
    let(:tank) { create(:tank) }
    let(:supplier) { create(:supplier, company: tank.company) }

    it "is purchases plus freight minus payments" do
      create(:fuel_purchase, tank: tank, supplier: supplier, invoice_litres: 1000, rate_per_litre: 250, freight_amount: 2000)
      create(:supplier_payment, supplier: supplier, amount: 100_000)

      expect(supplier.balance).to eq(152_000)
      expect(Supplier.balances[supplier.id]).to eq(152_000)
    end
  end
end
