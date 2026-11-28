# Blocks create/update/destroy of records dated in a closed month (for everyone, incl. admins).
#   lock_by_month date: :purchased_on              # a date column
#   lock_by_month date: :period_date, column: nil  # a method (no "was" value to check)
module MonthLockable
  extend ActiveSupport::Concern

  included do
    class_attribute :month_lock_date, :month_lock_column
  end

  class_methods do
    def lock_by_month(date:, column: date)
      self.month_lock_date = date
      self.month_lock_column = column
      validate :month_must_be_open
      before_destroy :month_must_be_open_for_destroy, prepend: true
    end
  end

  def month_locked?
    month_lock_dates.any? { |d| MonthClosing.closed?(month_lock_station, d) }
  end

  private

  def month_lock_station
    station
  end

  # New date and (when it's a column being changed) the stored date.
  def month_lock_dates
    dates = [ public_send(month_lock_date) ]
    dates << attribute_in_database(month_lock_column) if month_lock_column && persisted?
    dates.compact.map(&:to_date).uniq
  end

  def month_must_be_open
    errors.add(:base, "This month is closed for #{month_lock_station&.name}. Ask the owner to reopen it.") if month_locked?
  end

  def month_must_be_open_for_destroy
    return unless month_locked?

    errors.add(:base, "This month is closed for #{month_lock_station&.name}. Ask the owner to reopen it.")
    throw :abort
  end
end
