# Parses ?from=&to= (yyyy-mm-dd) with a default range.
module DateRangeFilter
  extend ActiveSupport::Concern

  included do
    helper_method :date_from, :date_to
  end

  private

  def date_from
    @date_from ||= parse_date(params[:from]) || default_date_from
  end

  def date_to
    @date_to ||= parse_date(params[:to]) || Time.zone.today
  end

  def default_date_from
    Time.zone.today.beginning_of_month
  end

  def parse_date(value)
    Date.iso8601(value) if value.present?
  rescue Date::Error
    nil
  end
end
