# Money an attendant owes the station (cash shortage at shift close).
class StaffDue < ApplicationRecord
  include StationScoped
  audited

  belongs_to :user
  belongs_to :shift, optional: true
  belongs_to :settled_by, class_name: "User", optional: true

  enum :status, { open: "open", deducted: "deducted", paid: "paid" }, validate: true

  validates :amount, numericality: { greater_than: 0 }
  validates :settled_on, presence: true, unless: :open?

  scope :recent_first, -> { order(created_at: :desc, id: :desc) }

  def settle!(status:, by:, on: Time.zone.today)
    raise ArgumentError, "Invalid status" unless %w[deducted paid].include?(status.to_s)

    update!(status: status, settled_by: by, settled_on: on)
  end
end
