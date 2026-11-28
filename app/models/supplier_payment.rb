class SupplierPayment < ApplicationRecord
  acts_as_tenant :company
  audited

  belongs_to :supplier
  belongs_to :recorded_by, class_name: "User"

  validates :amount, numericality: { greater_than: 0 }
  validates :paid_on, presence: true
  validate { errors.add(:paid_on, "can't be in the future") if paid_on && paid_on > Time.zone.today }

  scope :recent_first, -> { order(paid_on: :desc, id: :desc) }
end
