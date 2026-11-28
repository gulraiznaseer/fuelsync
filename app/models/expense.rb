class Expense < ApplicationRecord
  include StationScoped
  include MonthLockable
  audited

  belongs_to :expense_category
  belongs_to :shift, optional: true
  belongs_to :recorded_by, class_name: "User"

  lock_by_month date: :spent_on

  validates :amount, numericality: { greater_than: 0 }
  validates :spent_on, presence: true
  validate { errors.add(:spent_on, "can't be in the future") if spent_on && spent_on > Time.zone.today }
  validate :shift_matches_station

  before_validation { self.spent_on = shift.price_date if shift && new_record? }

  scope :recent_first, -> { order(spent_on: :desc, id: :desc) }
  scope :between, ->(from, to) { where(spent_on: from..to) }

  def from_shift_cash?
    shift_id.present?
  end

  private

  def shift_matches_station
    errors.add(:shift, "must be at the same station") if shift && station && shift.station_id != station.id
  end
end
