# What the company owes each supplier as of a date (purchases incl. freight minus payments).
# Suppliers are company-wide, so this report is not split by station.
class SupplierBalancesReport < BaseReport
  Row = Data.define(:supplier, :purchased, :paid) do
    def balance = purchased - paid
  end

  def initialize(as_of:)
    super(stations: nil, to: as_of)
  end

  def rows
    @rows ||= begin
      suppliers = Supplier.ordered.to_a
      purchased = FuelPurchase.where(purchased_on: ..to).group(:supplier_id).sum("total_amount + COALESCE(freight_amount, 0)")
      paid = SupplierPayment.where(paid_on: ..to).group(:supplier_id).sum(:amount)
      suppliers.map { |s| Row.new(supplier: s, purchased: purchased.fetch(s.id, 0).to_d, paid: paid.fetch(s.id, 0).to_d) }
    end
  end

  def total_balance
    rows.sum(0.to_d, &:balance)
  end

  private

  def csv_headers = [ "Supplier", "Total purchased", "Total paid", "Balance" ]

  def csv_rows
    rows.map { |r| [ r.supplier.name, decimal(r.purchased), decimal(r.paid), decimal(r.balance) ] }
  end
end
