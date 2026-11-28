class FuelPurchase < ApplicationRecord
  include StationScoped
  include MonthLockable
  audited

  lock_by_month date: :purchased_on

  belongs_to :tank
  belongs_to :supplier
  belongs_to :created_by, class_name: "User"
  has_many :stock_movements, as: :source, dependent: nil

  normalizes :invoice_number, with: ->(v) { v.strip.presence }

  validates :invoice_litres, :received_litres, :rate_per_litre, numericality: { greater_than: 0 }
  validates :freight_amount, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true
  validates :purchased_on, presence: true
  validates :invoice_number, uniqueness: { scope: :station_id, case_sensitive: false }, allow_nil: true
  validate :purchased_on_not_in_future
  validate :tank_matches_station

  before_validation :calculate_total

  scope :recent_first, -> { order(purchased_on: :desc, id: :desc) }
  scope :between, ->(from, to) { where(purchased_on: from..to) }

  def shortage_litres
    invoice_litres.to_d - received_litres.to_d
  end

  def total_cost
    total_amount.to_d + freight_amount.to_d
  end

  # Cost of each litre that actually went into the tank (shortage and freight included).
  def unit_cost
    return 0.to_d unless received_litres.to_d.positive?

    total_cost / received_litres.to_d
  end

  private

  def calculate_total
    self.total_amount = (invoice_litres.to_d * rate_per_litre.to_d).round(2) if invoice_litres && rate_per_litre
  end

  def purchased_on_not_in_future
    errors.add(:purchased_on, "can't be in the future") if purchased_on && purchased_on > Time.zone.today
  end

  def tank_matches_station
    errors.add(:tank, "must belong to the selected station") if tank && station_id && tank.station_id != station_id
  end
end
