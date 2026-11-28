# The station a page works on: managers/attendants always use their own station;
# admins (and super admins viewing a company) pick one with ?station_id=.
module StationContext
  extend ActiveSupport::Concern

  included do
    helper_method :current_station, :station_choices_for_context
  end

  private

  def current_station
    @current_station ||=
      if current_user.station_role?
        current_user.station
      else
        stations = Station.accessible_by(current_ability).active.ordered
        stations.find_by(id: params[:station_id]) || (stations.first if stations.one?)
      end
  end

  def station_choices_for_context
    Station.accessible_by(current_ability).active.ordered.pluck(:name, :id)
  end
end
