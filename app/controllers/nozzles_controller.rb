class NozzlesController < ApplicationController
  load_and_authorize_resource :pump, only: %i[new create]
  load_and_authorize_resource through: :pump, only: %i[new create]
  load_and_authorize_resource only: %i[edit update]

  def new; end

  def create
    if @nozzle.save
      redirect_to pumps_path(station_id: @pump.station_id), notice: "Nozzle added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    attrs = nozzle_params
    attrs = attrs.except(:initial_meter, :tank_id) if @nozzle.nozzle_readings.exists?
    if @nozzle.update(attrs)
      redirect_to pumps_path(station_id: @nozzle.pump.station_id), notice: "Nozzle updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # Initial meter and tank are fixed once the nozzle has been used in a shift.
  def nozzle_params
    params.require(:nozzle).permit(:label, :tank_id, :initial_meter, :active)
  end
end
