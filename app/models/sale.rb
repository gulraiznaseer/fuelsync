# A credit or card sale entered during a shift. Stock is NOT changed here —
# it is reduced once at shift close from the meters.
class Sale < ApplicationRecord
  acts_as_tenant :company
  include MonthLockable
  audited

  lock_by_month date: :period_date, column: nil

  delegate :station, to: :shift, allow_nil: true

  belongs_to :shift
  belongs_to :nozzle
  belongs_to :customer, optional: true
  belongs_to :card_machine, optional: true
  belongs_to :created_by, class_name: "User"

  enum :payment_method, { credit: "credit", card: "card" }, validate: true

  normalizes :vehicle_number, :invoice_number, :batch_number, with: ->(v) { v.strip.upcase.presence }

  validates :litres, :rate_per_litre, :amount, numericality: { greater_than: 0 }
  validates :occurred_at, presence: true
  validates :customer, presence: true, if: :credit?
  validates :card_machine, :invoice_number, :batch_number, presence: true, if: :card?
  validates :invoice_number, uniqueness: { scope: %i[card_machine_id batch_number], message: "with this batch is already recorded on this card machine" },
                             if: :card?
  validate :nozzle_in_shift
  validate :same_station

  before_validation { self.company = shift.station&.company if shift }

  scope :recent_first, -> { order(occurred_at: :desc, id: :desc) }

  def period_date
    shift&.price_date
  end

  def tank_return?
    credit? && customer&.tank_return?
  end

  private

  def nozzle_in_shift
    return unless shift && nozzle

    errors.add(:nozzle, "is not part of this shift") unless shift.nozzle_readings.any? { |r| r.nozzle_id == nozzle_id }
  end

  def same_station
    return unless shift

    errors.add(:customer, "must belong to this station") if customer && customer.station_id != shift.station_id
    errors.add(:card_machine, "must belong to this station") if card_machine && card_machine.station_id != shift.station_id
  end
end
