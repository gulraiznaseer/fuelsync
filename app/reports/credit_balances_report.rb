# Each credit customer's balance as of a date: credit sales up to that day minus payments up to that day.
class CreditBalancesReport < BaseReport
  Row = Data.define(:customer, :credit, :paid) do
    def balance = credit - paid
  end

  def initialize(stations:, as_of:, include_zero: false)
    super(stations: stations, to: as_of)
    @include_zero = include_zero
  end

  def rows
    @rows ||= begin
      customers = Customer.regular.where(station: stations).includes(:station).ordered.to_a
      credit = Sale.credit.where(customer_id: customers.map(&:id)).where(occurred_at: ..to.end_of_day).group(:customer_id).sum(:amount)
      paid = Payment.where(customer_id: customers.map(&:id)).where(paid_on: ..to).group(:customer_id).sum(:amount)
      list = customers.map { |c| Row.new(customer: c, credit: credit.fetch(c.id, 0).to_d, paid: paid.fetch(c.id, 0).to_d) }
      @include_zero ? list : list.reject { |r| r.balance.zero? }
    end
  end

  def total_balance
    rows.sum(0.to_d, &:balance)
  end

  private

  def csv_headers = [ "Station", "Customer", "Phone", "Total credit", "Total paid", "Balance" ]

  def csv_rows
    rows.map { |r| [ r.customer.station.name, r.customer.name, r.customer.phone, decimal(r.credit), decimal(r.paid), decimal(r.balance) ] }
  end
end
