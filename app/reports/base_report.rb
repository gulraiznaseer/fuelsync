require "csv"

# Report objects: build rows for a station scope and date range, render CSV.
class BaseReport
  attr_reader :stations, :from, :to

  # stations: relation of stations the viewer may see (already filtered to one when chosen)
  def initialize(stations:, from: nil, to: nil)
    @stations = stations
    @from = from
    @to = to
  end

  def to_csv
    CSV.generate do |csv|
      csv << csv_headers
      csv_rows.each { |row| csv << row }
    end
  end

  private

  def range
    from.beginning_of_day..to.end_of_day
  end

  def decimal(value)
    format("%.2f", value.to_d)
  end
end
