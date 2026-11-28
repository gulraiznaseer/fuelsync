# Profit for a period, per station and fuel, using moving-average cost.
#   Revenue        = metered amount of closed shifts (by shift start date) − tank returns
#   Cost of sales  = litres sold × average cost at the time − tank returns at average cost
#   Gross profit   = revenue − cost of sales
#   Stock gain/loss= dip adjustments valued at average cost (by dip date)
#   Expenses       = per station (by expense date)
#   Net profit     = gross profit + stock gain/loss − expenses
class ProfitReport < BaseReport
  FuelRow = Data.define(:station, :fuel_type, :litres, :revenue, :cost, :stock_variance) do
    def gross_profit = revenue - cost
    def margin_per_litre = litres.zero? ? 0.to_d : (gross_profit / litres).round(2)
  end

  StationRow = Data.define(:station, :fuel_rows, :expenses) do
    def revenue = fuel_rows.sum(0.to_d, &:revenue)
    def cost = fuel_rows.sum(0.to_d, &:cost)
    def gross_profit = revenue - cost
    def stock_variance = fuel_rows.sum(0.to_d, &:stock_variance)
    def net_profit = gross_profit + stock_variance - expenses
    def litres = fuel_rows.sum(0.to_d, &:litres)
  end

  def rows
    @rows ||= station_list.map do |station|
      fuel_types = (revenue_by_fuel.keys.select { |s, _| s == station.id }.map(&:last) | costs.keys.select { |s, _| s == station.id }.map(&:last)).sort
      fuel_rows = fuel_types.map do |fuel|
        litres, revenue = revenue_by_fuel.fetch([ station.id, fuel ], [ 0, 0 ])
        cost, variance = costs.fetch([ station.id, fuel ], [ 0, 0 ])
        FuelRow.new(station: station, fuel_type: fuel, litres: litres.to_d, revenue: revenue.to_d, cost: cost.to_d, stock_variance: variance.to_d)
      end
      StationRow.new(station: station, fuel_rows: fuel_rows, expenses: expenses_by_station.fetch(station.id, 0).to_d)
    end
  end

  def totals
    %i[litres revenue cost gross_profit stock_variance expenses net_profit].index_with { |attr| rows.sum(0.to_d) { |r| r.public_send(attr) } }
  end

  private

  def station_list
    @station_list ||= Station.where(id: stations).ordered.to_a
  end

  def closed_shifts
    Shift.closed.where(station: station_list, price_date: from..to)
  end

  # [station_id, fuel] => [litres net of tank returns, revenue net of tank returns]
  def revenue_by_fuel
    @revenue_by_fuel ||= begin
      meters = NozzleReading.joins(:shift, nozzle: { tank: :fuel_type }).merge(closed_shifts)
        .group("shifts.station_id", "fuel_types.name")
        .pluck(Arel.sql("shifts.station_id, fuel_types.name, SUM(closing_meter - opening_meter), SUM(ROUND((closing_meter - opening_meter) * rate_per_litre, 2))"))
      returns = Sale.credit.joins(:customer, :shift, nozzle: { tank: :fuel_type }).merge(closed_shifts)
        .where(customers: { system_kind: Customer::TANK_RETURN })
        .group("shifts.station_id", "fuel_types.name").pluck(Arel.sql("shifts.station_id, fuel_types.name, SUM(sales.litres), SUM(sales.amount)"))
        .to_h { |s, f, l, a| [ [ s, f ], [ l, a ] ] }
      meters.to_h do |station_id, fuel, litres, amount|
        ret_litres, ret_amount = returns.fetch([ station_id, fuel ], [ 0, 0 ])
        [ [ station_id, fuel ], [ litres - ret_litres, amount - ret_amount ] ]
      end
    end
  end

  # [station_id, fuel] => [cost of sales, stock gain/loss value]
  def costs
    @costs ||= begin
      result = Hash.new { |h, k| h[k] = [ 0.to_d, 0.to_d ] }
      Tank.where(station: station_list).includes(:fuel_type).find_each do |tank|
        key = [ tank.station_id, tank.fuel_type.name ]
        TankCosting.new(tank).entries.each do |entry|
          bucket, date = classify(entry.movement)
          next unless bucket && date && (from..to).cover?(date)

          if bucket == :cost
            result[key][0] -= entry.value # sales are negative values; returns positive
          else
            result[key][1] += entry.value
          end
        end
      end
      result
    end
  end

  # Which bucket a ledger row belongs to, and the date it counts on.
  # Rows whose source record was deleted are reversed by a matching correction, so both are skipped.
  def classify(movement)
    source = movement.source
    case [ movement.kind, source ]
    in [ "sale", NozzleReading ] then [ :cost, source.shift.price_date ]
    in [ "tank_return" | "correction", Sale ] then [ :cost, source.shift.price_date ]
    in [ "dip_adjustment" | "correction", TankReading ] then [ :variance, source.read_at.to_date ]
    else nil
    end
  end

  def expenses_by_station
    @expenses_by_station ||= Expense.where(station: station_list, spent_on: from..to).group(:station_id).sum(:amount)
  end

  def csv_headers
    [ "Station", "Fuel", "Litres sold", "Revenue", "Cost of sales", "Gross profit", "Margin per litre", "Stock gain/loss" ]
  end

  def csv_rows
    rows.flat_map do |station_row|
      station_row.fuel_rows.map do |r|
        [ r.station.name, r.fuel_type, decimal(r.litres), decimal(r.revenue), decimal(r.cost), decimal(r.gross_profit), decimal(r.margin_per_litre), decimal(r.stock_variance) ]
      end + [
        [ station_row.station.name, "Expenses", nil, nil, nil, nil, nil, decimal(-station_row.expenses) ],
        [ station_row.station.name, "NET PROFIT", decimal(station_row.litres), decimal(station_row.revenue), decimal(station_row.cost),
          decimal(station_row.gross_profit), nil, decimal(station_row.net_profit) ]
      ]
    end
  end
end
