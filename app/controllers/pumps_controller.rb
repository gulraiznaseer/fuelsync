class PumpsController < ApplicationController
  include StationContext

  load_and_authorize_resource except: :create

  def index
    pumps = @pumps.includes(:station, nozzles: { tank: :fuel_type }).order("stations.name", :label).references(:station)
    pumps = pumps.where(station: current_station) if current_station
    @pagy, @pumps = pagy(pumps)
  end

  def new
    @pump.station ||= current_station
  end

  def create
    @pump = Pump.new(pump_params)
    @pump.station = current_user.station if current_user.station_role?
    authorize! :create, @pump

    if @pump.save
      redirect_to pumps_path(station_id: @pump.station_id), notice: "Pump created. Now add its nozzles."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @pump.update(pump_params.except(:station_id))
      redirect_to pumps_path(station_id: @pump.station_id), notice: "Pump updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def pump_params
    params.require(:pump).permit(:station_id, :label, :status)
  end
end
