class Shift < ApplicationRecord
  include StationScoped
  include MonthLockable
  audited

  lock_by_month date: :price_date

  belongs_to :user
  belongs_to :opened_by, class_name: "User"
  belongs_to :closed_by, class_name: "User", optional: true
  has_many :nozzle_readings, dependent: :destroy
  has_many :nozzles, through: :nozzle_readings
  has_many :sales, dependent: :restrict_with_error
  has_many :expenses, dependent: :restrict_with_error
  has_one :staff_due, dependent: :nullify

  validates :started_at, :price_date, presence: true
  validate :user_works_at_station
  validate :one_open_shift_per_user, on: :create

  scope :open, -> { where(ended_at: nil) }
  scope :closed, -> { where.not(ended_at: nil) }
  scope :recent_first, -> { order(started_at: :desc, id: :desc) }

  def open?
    ended_at.nil?
  end

  def closed?
    !open?
  end

  def status
    open? ? "open" : "closed"
  end

  # Live (open) or snapshot (closed) reconciliation.
  def reconciliation
    Reconciliation.new(self)
  end

  def short?
    cash_difference.to_d.negative?
  end

  def excess?
    cash_difference.to_d.positive?
  end

  private

  def user_works_at_station
    return unless user && station

    errors.add(:user, "must be an attendant or manager of this station") unless user.station_id == station_id
  end

  def one_open_shift_per_user
    errors.add(:user, "already has an open shift") if user && Shift.open.where(user: user).exists?
  end
end
