class SupplierPayment < ApplicationRecord
  acts_as_tenant :company
  audited

  belongs_to :supplier
  belongs_to :recorded_by, class_name: "User"

  validates :amount, numericality: { greater_than: 0 }
  validates :paid_on, presence: true
  validate { errors.add(:paid_on, "can't be in the future") if paid_on && paid_on > Time.zone.today }

  validate :month_open
  before_destroy :month_open_for_destroy, prepend: true

  scope :recent_first, -> { order(paid_on: :desc, id: :desc) }

  # Supplier payments are company-wide: locked once every active station has closed the month.
  def month_locked?
    [ paid_on, (attribute_in_database(:paid_on) if persisted?) ].compact.uniq.any? do |date|
      stations = Station.where(company_id: company_id).active
      stations.exists? && stations.all? { |station| MonthClosing.closed?(station, date) }
    end
  end

  private

  def month_open
    errors.add(:base, "This month is closed for all stations") if month_locked?
  end

  def month_open_for_destroy
    return unless month_locked?

    errors.add(:base, "This month is closed for all stations")
    throw :abort
  end
end
