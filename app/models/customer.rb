class Customer < ApplicationRecord
  TANK_RETURN = "tank_return".freeze

  include StationScoped
  audited

  has_many :sales, dependent: :restrict_with_error
  has_many :payments, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { scope: :station_id, case_sensitive: false }
  validates :system_kind, inclusion: { in: [ TANK_RETURN ] }, allow_nil: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }
  scope :regular, -> { where(system_kind: nil) }

  # Built-in customer per station: test fuel returned to the tank is "sold" on credit to it,
  # so cash isn't short, and the litres go back into stock.
  def self.tank_return_for(station)
    find_or_create_by!(station: station, system_kind: TANK_RETURN) { |c| c.name = "Tank Return" }
  rescue ActiveRecord::RecordNotUnique
    find_by!(station: station, system_kind: TANK_RETURN)
  end

  def tank_return?
    system_kind == TANK_RETURN
  end

  def balance
    total_credit - total_paid
  end

  def total_credit
    sales.credit.sum(:amount)
  end

  def total_paid
    payments.sum(:amount)
  end

  # Balances for many customers in two queries.
  def self.balances
    credit = Sale.credit.group(:customer_id).sum(:amount)
    paid = Payment.group(:customer_id).sum(:amount)
    (credit.keys | paid.keys).index_with { |id| credit.fetch(id, 0) - paid.fetch(id, 0) }
  end
end
