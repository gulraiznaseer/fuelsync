class StationsController < ApplicationController
  load_and_authorize_resource

  def index
    @pagy, @stations = pagy(@stations.ordered)
  end

  def show
    @users = @station.users.ordered
  end

  def new; end

  def create
    if @station.save
      redirect_to @station, notice: "Station created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @station.update(station_params)
      redirect_to @station, notice: "Station updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def station_params
    params.require(:station).permit(:name, :city, :address, :phone, :active)
  end
end
