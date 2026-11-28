# Per day (shift start date) and fuel type: metered litres and amount from closed shifts,
# credit and card amounts, and the resulting expected cash.
class DailySalesReport < BaseReport
  Row = Data.define(:date, :fuel_type, :litres, :amount, :credit, :card, :tank_return_litres) do
    def expected_cash = amount - credit - card
  end

  def rows
    @rows ||= begin
      keys = (meter_totals.keys | sale_totals.keys).sort_by { |date, fuel| [ date, fuel ] }
      keys.map do |key|
        litres, amount = meter_totals.fetch(key, [ 0, 0 ])
        credit, card, returned = sale_totals.fetch(key, [ 0, 0, 0 ])
        Row.new(date: key[0], fuel_type: key[1], litres: litres.to_d, amount: amount.to_d, credit: credit.to_d,
                card: card.to_d, tank_return_litres: returned.to_d)
      end
    end
  end

  def totals
    %i[litres amount credit card expected_cash].index_with { |attr| rows.sum(0.to_d) { |r| r.public_send(attr) } }
  end

  # Litres and amount per fuel type for one day (dashboard).
  def by_fuel_type
    rows.group_by(&:fuel_type).transform_values do |list|
      { litres: list.sum(0.to_d, &:litres), amount: list.sum(0.to_d, &:amount) }
    end
  end

  private

  def closed_shifts
    Shift.closed.where(station: stations, price_date: from..to)
  end

  def meter_totals
    @meter_totals ||= NozzleReading.joins(:shift, nozzle: { tank: :fuel_type })
      .merge(closed_shifts)
      .group("shifts.price_date", "fuel_types.name")
      .pluck(Arel.sql("shifts.price_date, fuel_types.name, SUM(closing_meter - opening_meter), SUM(ROUND((closing_meter - opening_meter) * rate_per_litre, 2))"))
      .to_h { |date, fuel, litres, amount| [ [ date, fuel ], [ litres, amount ] ] }
  end

  def sale_totals
    @sale_totals ||= Sale.joins(:shift, nozzle: { tank: :fuel_type }).left_joins(:customer)
      .merge(closed_shifts)
      .group("shifts.price_date", "fuel_types.name")
      .pluck(Arel.sql(<<~SQL.squish))
        shifts.price_date, fuel_types.name,
        SUM(CASE WHEN sales.payment_method = 'credit' THEN sales.amount ELSE 0 END),
        SUM(CASE WHEN sales.payment_method = 'card' THEN sales.amount ELSE 0 END),
        SUM(CASE WHEN customers.system_kind = 'tank_return' THEN sales.litres ELSE 0 END)
      SQL
      .to_h { |date, fuel, credit, card, returned| [ [ date, fuel ], [ credit, card, returned ] ] }
  end

  def csv_headers
    [ "Date", "Fuel", "Litres", "Amount", "Credit", "Card", "Expected cash", "Tank return litres" ]
  end

  def csv_rows
    rows.map { |r| [ r.date.iso8601, r.fuel_type, decimal(r.litres), decimal(r.amount), decimal(r.credit), decimal(r.card), decimal(r.expected_cash), decimal(r.tank_return_litres) ] }
  end
end
