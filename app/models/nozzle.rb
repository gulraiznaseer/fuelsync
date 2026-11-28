class Nozzle < ApplicationRecord
  acts_as_tenant :company
  audited

  belongs_to :pump
  belongs_to :tank
  has_many :nozzle_readings, dependent: :restrict_with_error
  has_many :sales, dependent: :restrict_with_error
  has_one :fuel_type, through: :tank

  validates :label, presence: true, uniqueness: { scope: :pump_id, case_sensitive: false }
  validates :initial_meter, numericality: { greater_than_or_equal_to: 0 }
  validate :tank_in_same_station

  before_validation { self.company = pump.station&.company if pump }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { joins(:pump).order("pumps.label", :label) }
  scope :for_station, ->(station) { joins(:pump).where(pumps: { station_id: station }) }
  # Not currently in an open shift.
  scope :available, -> { where.not(id: NozzleReading.open.select(:nozzle_id)) }

  delegate :station, :station_id, to: :pump

  def name
    "#{pump.label} · #{label} (#{tank.fuel_type.name})"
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
    errors.add(:tank, "must be in the same station as the pump") if tank && pump && tank.station_id != pump.station_id
  end
end
