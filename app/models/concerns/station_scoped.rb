# For records that belong to a station: keeps company_id in sync with the station
# so tenant scoping (acts_as_tenant) and station scoping always agree.
module StationScoped
  extend ActiveSupport::Concern

  included do
    acts_as_tenant :company
    belongs_to :station

    before_validation { self.company = station.company if station }
  end
end
