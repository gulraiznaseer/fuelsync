class NozzlesController < ApplicationController
  include StationContext

  load_and_authorize_resource except: :create

  def index
    nozzles = @nozzles.includes(:station, tank: :fuel_type).order("stations.name").ordered.references(:station)
    nozzles = nozzles.where(station: current_station) if current_station
    @pagy, @nozzles = pagy(nozzles)
  end

  def new
    @nozzle.station ||= current_station
  end

  def create
    @nozzle = Nozzle.new(nozzle_params)
    @nozzle.station = current_user.station if current_user.station_role?
    authorize! :create, @nozzle

    if @nozzle.save
      redirect_to nozzles_path(station_id: @nozzle.station_id), notice: "Nozzle added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    attrs = nozzle_params.except(:station_id)
    attrs = attrs.except(:initial_meter, :tank_id) if @nozzle.nozzle_readings.exists?
    if @nozzle.update(attrs)
      redirect_to nozzles_path(station_id: @nozzle.station_id), notice: "Nozzle updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # Initial meter and tank are fixed once the nozzle has been used in a shift.
  def nozzle_params
    params.require(:nozzle).permit(:station_id, :label, :tank_id, :initial_meter, :active)
  end
end
