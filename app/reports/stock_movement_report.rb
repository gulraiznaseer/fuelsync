# Per tank for a period: opening stock, movements by kind, closing stock — all from the stock ledger.
class StockMovementReport < BaseReport
  KIND_COLUMNS = { "purchase" => :purchases, "sale" => :sales, "tank_return" => :tank_returns,
                   "dip_adjustment" => :dip_variance, "correction" => :corrections, "opening" => :opening_entries }.freeze

  Row = Data.define(:tank, :opening, :purchases, :sales, :tank_returns, :dip_variance, :corrections, :opening_entries, :closing)

  def rows
    @rows ||= tanks.map do |tank|
      sums = period_sums.fetch(tank.id, {})
      values = KIND_COLUMNS.to_h { |kind, column| [ column, sums.fetch(kind, 0).to_d ] }
      opening = opening_balances.fetch(tank.id, 0).to_d
      Row.new(tank: tank, opening: opening, closing: opening + values.values.sum, **values)
    end
  end

  def totals
    (%i[opening closing] + KIND_COLUMNS.values).index_with { |attr| rows.sum(0.to_d) { |r| r.public_send(attr) } }
  end

  private

  def tanks
    @tanks ||= Tank.where(station: stations).includes(:station, :fuel_type).order("stations.name", :label).references(:station).to_a
  end

  # Balance after the last movement before the period (0 if none).
  def opening_balances
    @opening_balances ||= StockMovement.where(tank_id: tanks.map(&:id)).where(occurred_at: ...from.beginning_of_day)
      .select("DISTINCT ON (tank_id) tank_id, balance_after_litres").order(:tank_id, occurred_at: :desc, id: :desc)
      .to_h { |m| [ m.tank_id, m.balance_after_litres ] }
  end

  def period_sums
    @period_sums ||= StockMovement.where(tank_id: tanks.map(&:id), occurred_at: range).group(:tank_id, :kind).sum(:quantity_litres)
      .each_with_object(Hash.new { |h, k| h[k] = {} }) { |((tank_id, kind), qty), acc| acc[tank_id][kind] = qty }
  end

  def csv_headers
    [ "Station", "Tank", "Fuel", "Opening", "Purchases", "Sales", "Tank returns", "Dip variance", "Corrections", "Opening entries", "Closing" ]
  end

  def csv_rows
    rows.map do |r|
      [ r.tank.station.name, r.tank.label, r.tank.fuel_type.name, *[ r.opening, r.purchases, r.sales, r.tank_returns, r.dip_variance,
                                                                    r.corrections, r.opening_entries, r.closing ].map { decimal(_1) } ]
    end
  end
end
