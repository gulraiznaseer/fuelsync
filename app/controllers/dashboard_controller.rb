class DashboardController < ApplicationController
  include StationContext

  skip_authorization_check

  def show
    return if current_user.super_admin? && !viewing_company
    return load_attendant if current_user.attendant?

    stations = Station.accessible_by(current_ability).active
    stations = stations.where(id: current_station.id) if current_station
    @today = Time.zone.today
    @sales_today = DailySalesReport.new(stations: stations, from: @today, to: @today)
    @tanks = Tank.active.where(station: stations).includes(:station, :fuel_type).order("stations.name", :label).references(:station)
    @open_shifts = Shift.open.where(station: stations).includes(:user, :station, nozzle_readings: { nozzle: :pump }).order(:started_at)
    @open_dues = StaffDue.open.where(station: stations)
    @credit_outstanding = CreditBalancesReport.new(stations: stations, as_of: @today).total_balance
    @upcoming_prices = FuelPrice.where(station: stations, effective_from: Time.zone.tomorrow).includes(:fuel_type, :station)
  end

  private

  def load_attendant
    @my_shift = current_user.shifts.open.includes(nozzle_readings: { nozzle: [ :pump, { tank: :fuel_type } ] }).first
    @my_open_dues = current_user.staff_dues.open.sum(:amount)
  end
end
