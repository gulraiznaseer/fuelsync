class Nozzle < ApplicationRecord
  include StationScoped
  audited

  belongs_to :tank
  has_many :nozzle_readings, dependent: :restrict_with_error
  has_many :sales, dependent: :restrict_with_error
  has_one :fuel_type, through: :tank

  validates :label, presence: true, uniqueness: { scope: :station_id, case_sensitive: false }
  validates :initial_meter, numericality: { greater_than_or_equal_to: 0 }
  validate :tank_in_same_station

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:label) }
  scope :for_station, ->(station) { where(station: station) }
  # Not currently in an open shift.
  scope :available, -> { where.not(id: NozzleReading.open.select(:nozzle_id)) }

  def name
    "#{label} (#{tank.fuel_type.name})"
  end

  # Opening meter for the next shift: the last closing reading, or the initial meter.
  def last_meter
    nozzle_readings.where.not(closing_meter: nil).order(:created_at, :id).last&.closing_meter || initial_meter
  end

  def in_open_shift?
    nozzle_readings.open.exists?
  end

  private

  def tank_in_same_station
    errors.add(:tank, "must be in the same station") if tank && station && tank.station != station
  end
end
