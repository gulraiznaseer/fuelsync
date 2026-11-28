class TankReading < ApplicationRecord
  acts_as_tenant :company
  include MonthLockable
  audited

  lock_by_month date: :read_at

  delegate :station, to: :tank, allow_nil: true

  belongs_to :tank
  belongs_to :recorded_by, class_name: "User"
  has_many :stock_movements, as: :source, dependent: nil

  validates :dip_litres, numericality: { greater_than_or_equal_to: 0 }
  validates :book_litres, numericality: { greater_than_or_equal_to: 0 }
  validates :read_at, presence: true
  validate :dip_within_capacity
  validate :read_at_not_in_future

  before_validation { self.company = tank.station&.company if tank }

  scope :recent_first, -> { order(read_at: :desc, id: :desc) }

  # Computed in Ruby too, so unsaved readings show the right variance.
  def variance_litres
    dip_litres.to_d - book_litres.to_d
  end

  private

  def dip_within_capacity
    return unless tank && dip_litres && dip_litres > tank.capacity_litres

    errors.add(:dip_litres, "can't exceed tank capacity (#{tank.capacity_litres.to_s('F')} L)")
  end

  def read_at_not_in_future
    errors.add(:read_at, "can't be in the future") if read_at && read_at > 5.minutes.from_now
  end
end
