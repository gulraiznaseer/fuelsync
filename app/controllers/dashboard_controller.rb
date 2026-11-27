class DashboardController < ApplicationController
  skip_authorization_check

  def show
    @stations = Station.accessible_by(current_ability).active.ordered
  end
end
