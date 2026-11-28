class TanksController < ApplicationController
  load_and_authorize_resource except: :create

  def index
    tanks = @tanks.includes(:station, :fuel_type).order("stations.name", :label).references(:station)
    tanks = tanks.where(station_id: params[:station_id]) if params[:station_id].present?
    @pagy, @tanks = pagy(tanks)
  end

  def show
    @pagy, @movements = pagy(@tank.stock_movements.includes(:created_by).recent_first)
    @costing = @tank.costing
  end

  def new
    @tank.station ||= current_user.station
  end

  def create
    @tank = Tank.new(tank_params)
    @tank.station = current_user.station if current_user.manager?
    authorize! :create, @tank

    result = Tanks::Create.call(tank: @tank, opening_stock: params.dig(:tank, :opening_stock),
                                opening_cost: params.dig(:tank, :opening_cost), user: current_user)
    if result.success?
      redirect_to @tank, notice: "Tank created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @tank.update(tank_params.except(:station_id, :fuel_type_id))
      redirect_to @tank, notice: "Tank updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # Stock is never edited directly — only through purchases, sales, dips and corrections.
  def tank_params
    params.require(:tank).permit(:station_id, :fuel_type_id, :label, :capacity_litres, :active)
  end
end
