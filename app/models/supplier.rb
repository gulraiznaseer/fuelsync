class Supplier < ApplicationRecord
  acts_as_tenant :company
  audited

  has_many :fuel_purchases, dependent: :restrict_with_error
  has_many :supplier_payments, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { scope: :company_id, case_sensitive: false }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }

  # What we owe: purchases (incl. freight) minus payments.
  def balance
    total_purchased - total_paid
  end

  def total_purchased
    fuel_purchases.sum("total_amount + COALESCE(freight_amount, 0)")
  end

  def total_paid
    supplier_payments.sum(:amount)
  end

  # Balances for many suppliers in two queries.
  def self.balances
    purchased = FuelPurchase.group(:supplier_id).sum("total_amount + COALESCE(freight_amount, 0)")
    paid = SupplierPayment.group(:supplier_id).sum(:amount)
    (purchased.keys | paid.keys).index_with { |id| purchased.fetch(id, 0) - paid.fetch(id, 0) }
  end
end
