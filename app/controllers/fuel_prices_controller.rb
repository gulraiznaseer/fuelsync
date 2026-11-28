class FuelPricesController < ApplicationController
  include StationContext

  load_and_authorize_resource except: %i[new create]

  def index
    prices = @fuel_prices.includes(:station, :fuel_type, :created_by).recent_first
    prices = prices.where(station: current_station) if current_station
    @current_prices = current_prices
    @pagy, @fuel_prices = pagy(prices)
  end

  def new
    @fuel_price = FuelPrice.new(station: current_station, effective_from: Time.zone.tomorrow, fuel_type_id: params[:fuel_type_id])
    authorize! :create, FuelPrice
  end

  def create
    @fuel_price = FuelPrice.new(fuel_price_params)
    @fuel_price.station = current_user.station if current_user.station_role?
    @fuel_price.created_by = current_user
    authorize! :create, @fuel_price

    if @fuel_price.save
      redirect_to fuel_prices_path(station_id: @fuel_price.station_id), notice: "Price saved for #{@fuel_price.fuel_type.name} from #{helpers.fmt_date(@fuel_price.effective_from)}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @fuel_price.update(fuel_price_params.slice(:price_per_litre, :effective_from))
      redirect_to fuel_prices_path(station_id: @fuel_price.station_id), notice: "Price updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @fuel_price.destroy!
    redirect_to fuel_prices_path(station_id: @fuel_price.station_id), notice: "Price removed.", status: :see_other
  end

  private

  def current_prices
    return [] unless current_station

    fuel_type_ids = current_station.tanks.active.distinct.pluck(:fuel_type_id)
    FuelType.where(id: fuel_type_ids).ordered.map do |fuel_type|
      [ fuel_type, FuelPrice.for(station: current_station, fuel_type: fuel_type),
        FuelPrice.where(station: current_station, fuel_type: fuel_type).where("effective_from > ?", Time.zone.today).order(:effective_from).first ]
    end
  end

  def fuel_price_params
    params.require(:fuel_price).permit(:station_id, :fuel_type_id, :price_per_litre, :effective_from)
  end
end
