class MonthClosingsController < ApplicationController
  include StationContext

  load_and_authorize_resource only: %i[index destroy]

  def index
    @stations = current_station ? [ current_station ] : Station.accessible_by(current_ability).active.ordered.to_a
    @months = (1..12).map { |i| Time.zone.today.beginning_of_month << i }
    @closings = MonthClosing.where(station: @stations, month: @months).index_by { |c| [ c.station_id, c.month ] }
  end

  def create
    station = Station.accessible_by(current_ability).find(params[:station_id])
    closing = MonthClosing.new(station: station, month: Date.iso8601(params[:month]), closed_by: current_user, closed_at: Time.current)
    authorize! :create, closing

    if closing.save
      redirect_to month_closings_path(station_id: params[:return_station_id]), notice: "#{closing.month.strftime('%B %Y')} closed for #{station.name}."
    else
      redirect_to month_closings_path(station_id: params[:return_station_id]), alert: closing.errors.full_messages.to_sentence
    end
  rescue Date::Error
    redirect_to month_closings_path, alert: "Invalid month"
  end

  # Reopen
  def destroy
    @month_closing.reopen!(reason: params[:reason])
    redirect_to month_closings_path(station_id: params[:return_station_id]), notice: "#{@month_closing.month.strftime('%B %Y')} reopened for #{@month_closing.station.name}.", status: :see_other
  rescue ActiveRecord::RecordInvalid => e
    redirect_to month_closings_path(station_id: params[:return_station_id]), alert: e.record.errors.full_messages.to_sentence, status: :see_other
  end
end
