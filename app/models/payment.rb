class Payment < ApplicationRecord
  METHODS = { cash: "cash", bank_transfer: "bank_transfer", cheque: "cheque", online: "online" }.freeze

  acts_as_tenant :company
  include MonthLockable
  audited

  lock_by_month date: :paid_on

  delegate :station, to: :customer, allow_nil: true

  belongs_to :customer
  belongs_to :received_by, class_name: "User"

  enum :payment_method, METHODS, validate: true, prefix: :paid_by

  validates :amount, numericality: { greater_than: 0 }
  validates :paid_on, presence: true
  validate { errors.add(:paid_on, "can't be in the future") if paid_on && paid_on > Time.zone.today }
  validate { errors.add(:customer, "can't receive payments") if customer&.tank_return? }

  before_validation { self.company = customer.station&.company if customer }

  scope :recent_first, -> { order(paid_on: :desc, id: :desc) }
end
