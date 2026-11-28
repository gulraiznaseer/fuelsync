# A closed (locked) month for a station. Reopening deletes the row, audited with a reason.
class MonthClosing < ApplicationRecord
  include StationScoped
  audited

  belongs_to :closed_by, class_name: "User"

  validates :month, presence: true, uniqueness: { scope: :station_id, message: "is already closed" }
  validate :month_has_ended
  validate :no_open_shifts

  before_validation { self.month = month&.beginning_of_month }

  scope :recent_first, -> { order(month: :desc) }

  def self.closed?(station, date)
    return false unless station && date

    where(station: station, month: date.to_date.beginning_of_month).exists?
  end

  def self.close!(station:, month:, user:, notes: nil)
    create!(station: station, month: month, closed_by: user, closed_at: Time.current, notes: notes)
  end

  def reopen!(reason:)
    if reason.blank?
      errors.add(:base, "Give a reason for reopening")
      raise ActiveRecord::RecordInvalid, self
    end

    self.audit_comment = "Reopened: #{reason}"
    destroy!
  end

  private

  def month_has_ended
    errors.add(:month, "hasn't ended yet") if month && month.end_of_month >= Time.zone.today
  end

  def no_open_shifts
    return unless station && month

    if Shift.open.where(station: station, price_date: ..month.end_of_month).exists?
      errors.add(:base, "Close all open shifts that started in or before #{month.strftime('%B %Y')} first")
    end
  end
end
