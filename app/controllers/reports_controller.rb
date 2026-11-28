class ReportsController < ApplicationController
  include StationContext
  include DateRangeFilter

  before_action { authorize! :read, :reports }
  helper_method :as_of

  def index; end

  def daily_sales
    @report = DailySalesReport.new(stations: report_stations, from: date_from, to: date_to)
    respond_with_report("daily-sales")
  end

  def stock_movement
    @report = StockMovementReport.new(stations: report_stations, from: date_from, to: date_to)
    respond_with_report("stock-movement")
  end

  def profit
    @report = ProfitReport.new(stations: report_stations, from: date_from, to: date_to)
    respond_with_report("profit")
  end

  def expenses
    @report = ExpenseReport.new(stations: report_stations, from: date_from, to: date_to)
    respond_with_report("expenses")
  end

  def credit_balances
    @report = CreditBalancesReport.new(stations: report_stations, as_of: as_of, include_zero: params[:include_zero] == "1")
    respond_with_report("credit-balances")
  end

  def supplier_balances
    @report = SupplierBalancesReport.new(as_of: as_of)
    respond_with_report("supplier-balances")
  end

  private

  def report_stations
    scope = Station.accessible_by(current_ability)
    current_station ? scope.where(id: current_station.id) : scope
  end

  def as_of
    @as_of ||= parse_date(params[:as_of]) || Time.zone.today
  end

  def respond_with_report(name)
    respond_to do |format|
      format.html
      format.csv do
        suffix = action_name.in?(%w[credit_balances supplier_balances]) ? as_of.iso8601 : "#{date_from.iso8601}_to_#{date_to.iso8601}"
        send_data @report.to_csv, filename: "#{name}_#{suffix}.csv", type: "text/csv"
      end
    end
  end
end
