class ExpensesController < ApplicationController
  include StationContext
  include DateRangeFilter

  load_and_authorize_resource except: %i[new create]

  def index
    expenses = @expenses.includes(:station, :expense_category, :recorded_by).between(date_from, date_to).recent_first
    expenses = expenses.where(station: current_station) if current_station
    expenses = expenses.where(expense_category_id: params[:category_id]) if params[:category_id].present?
    @total = expenses.sum(:amount)
    @pagy, @expenses = pagy(expenses)
  end

  def new
    @expense = Expense.new(station: current_station, spent_on: Time.zone.today, client_uuid: SecureRandom.uuid)
    authorize! :create, Expense
  end

  # Normal expenses (managers/admins) and shift-cash expenses (from the shift page) both post here.
  def create
    @expense = Expense.new(expense_params)
    if @expense.shift
      @expense.station = @expense.shift.station
    elsif current_user.station_role?
      @expense.station = current_user.station
    end
    authorize! :create, @expense

    result = Expenses::Record.call(expense: @expense, user: current_user)
    if result.success?
      notice = "Expense of #{helpers.money(result.record.amount)} recorded."
      @expense.shift ? redirect_to(shift_path(@expense.shift, method: "expense"), notice: notice) : redirect_to(expenses_path, notice: notice)
    elsif @expense.shift
      redirect_to shift_path(@expense.shift, method: "expense"), alert: result.errors.to_sentence
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    result = Expenses::Update.call(expense: @expense, attributes: expense_params.slice(:expense_category_id, :amount, :spent_on, :description))
    if result.success?
      redirect_to expenses_path, notice: "Expense updated."
    else
      flash.now[:alert] = result.errors.to_sentence
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    result = Expenses::Destroy.call(expense: @expense)
    if result.success?
      redirect_to expenses_path, notice: "Expense deleted.", status: :see_other
    else
      redirect_to expenses_path, alert: result.errors.to_sentence, status: :see_other
    end
  end

  private

  def expense_params
    params.require(:expense).permit(:client_uuid, :station_id, :shift_id, :expense_category_id, :amount, :spent_on, :description)
  end
end
