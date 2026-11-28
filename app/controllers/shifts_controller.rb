class ShiftsController < ApplicationController
  include StationContext
  include DateRangeFilter

  load_and_authorize_resource only: %i[index show]
  before_action :load_shift_for_close, only: %i[close_form close]

  def index
    shifts = @shifts.includes(:user, :station).recent_first
    shifts = shifts.where(started_at: date_from.beginning_of_day..date_to.end_of_day) unless params[:status] == "open"
    shifts = shifts.open if params[:status] == "open"
    @pagy, @shifts = pagy(shifts)
  end

  def show
    @reconciliation = @shift.reconciliation
    @sales = @shift.sales.includes(:customer, :card_machine, :nozzle).recent_first
    @expenses = @shift.expenses.includes(:expense_category).order(:id)
    return unless @shift.open? && can?(:create, Sale.new(shift: @shift))

    @new_sale = Sale.new(payment_method: params[:method].presence_in(%w[credit card]) || "credit", client_uuid: SecureRandom.uuid)
    @new_expense = Expense.new(shift: @shift, client_uuid: SecureRandom.uuid) if can?(:create, Expense.new(shift: @shift, station: @shift.station))
  end

  def new
    authorize! :create, Shift
    redirect_to(shift_path(current_user.shifts.open.first), notice: "You already have an open shift.") and return if current_user.attendant? && current_user.shifts.open.exists?

    @client_uuid = SecureRandom.uuid
    load_open_form
  end

  def create
    station = current_user.station_role? ? current_user.station : Station.accessible_by(current_ability).find(params[:station_id])
    attendant = current_user.attendant? ? current_user : User.active.where(station: station).find(params[:user_id])
    authorize! :create, Shift.new(station: station, user: attendant, company: station.company)

    result = Shifts::Open.call(station: station, user: attendant, opened_by: current_user, nozzle_ids: params[:nozzle_ids],
                               opening_meters: params[:opening_meters]&.to_unsafe_h, client_uuid: params[:client_uuid], notes: params[:notes])
    if result.success?
      redirect_to result.record, notice: "Shift opened for #{attendant.name}."
    else
      @errors = result.errors
      @client_uuid = params[:client_uuid]
      @station_override = station
      load_open_form
      render :new, status: :unprocessable_entity
    end
  end

  def close_form; end

  def close
    result = Shifts::Close.call(shift: @shift, closing_meters: params[:closing_meters]&.to_unsafe_h || {},
                                cash_submitted: params[:cash_submitted], user: current_user, notes: params[:notes])
    if result.success?
      redirect_to @shift, notice: close_notice
    else
      @errors = result.errors
      render :close_form, status: :unprocessable_entity
    end
  end

  private

  def load_shift_for_close
    @shift = Shift.find(params[:id])
    authorize! :close, @shift
    redirect_to(@shift, alert: "Shift is already closed.") if @shift.closed?
  end

  def load_open_form
    @station = @station_override || current_station
    return unless @station

    @attendants = current_user.attendant? ? [ current_user ] : User.active.where(station: @station).where.not(id: Shift.open.select(:user_id)).ordered
    @nozzles = Nozzle.for_station(@station).active.available.includes(tank: :fuel_type).ordered
    @prices = @nozzles.map { |n| n.tank.fuel_type }.uniq.index_with { |ft| FuelPrice.for(station: @station, fuel_type: ft) }
  end

  def close_notice
    return "Shift closed. Cash matched." if @shift.cash_difference.zero?
    return "Shift closed. Cash short by #{helpers.money(-@shift.cash_difference)} — recorded as a due against #{@shift.user.name}." if @shift.short?

    "Shift closed. Cash excess of #{helpers.money(@shift.cash_difference)} kept by #{@shift.user.name}."
  end
end
