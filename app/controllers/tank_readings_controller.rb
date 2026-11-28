class TankReadingsController < ApplicationController
  include DateRangeFilter

  load_and_authorize_resource except: %i[new create]

  def index
    readings = @tank_readings.includes(:recorded_by, tank: %i[station fuel_type]).where(read_at: date_from.beginning_of_day..date_to.end_of_day).recent_first
    readings = readings.where(tank_id: params[:tank_id]) if params[:tank_id].present?
    @pagy, @tank_readings = pagy(readings)
  end

  def new
    @tank_reading = TankReading.new(tank_id: params[:tank_id])
    authorize! :create, TankReading
  end

  def create
    @tank_reading = TankReading.new(reading_params)
    authorize! :create, @tank_reading

    result = TankReadings::Record.call(reading: @tank_reading, user: current_user)
    if result.success?
      redirect_to tank_readings_path, notice: "Dip recorded. Variance: #{helpers.litres(@tank_reading.variance_litres)}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    result = TankReadings::Update.call(reading: @tank_reading, attributes: reading_params, user: current_user)
    if result.success?
      redirect_to tank_readings_path, notice: "Dip updated. Stock adjusted."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    result = TankReadings::Destroy.call(reading: @tank_reading, user: current_user)
    if result.success?
      redirect_to tank_readings_path, notice: "Dip deleted. Stock adjusted.", status: :see_other
    else
      redirect_to tank_readings_path, alert: result.errors.to_sentence, status: :see_other
    end
  end

  private

  def reading_params
    params.require(:tank_reading).permit(:tank_id, :dip_litres, :notes)
  end
end
