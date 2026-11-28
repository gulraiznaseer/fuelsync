class Tank < ApplicationRecord
  include StationScoped
  audited except: :current_stock_litres

  class StockError < StandardError; end

  belongs_to :fuel_type
  has_many :fuel_purchases, dependent: :restrict_with_error
  has_many :tank_readings, dependent: :restrict_with_error
  has_many :stock_movements, dependent: :restrict_with_error
  has_many :nozzles, dependent: :restrict_with_error

  validates :label, presence: true, uniqueness: { scope: :station_id, case_sensitive: false }
  validates :capacity_litres, numericality: { greater_than: 0 }
  validate :capacity_not_below_stock

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:label) }

  def name
    "#{label} (#{fuel_type.name})"
  end

  def free_space_litres
    capacity_litres - current_stock_litres
  end

  def fill_percent
    return 0 if capacity_litres.to_d.zero?

    (current_stock_litres / capacity_litres * 100).round(1)
  end

  def low_stock?(percent = Setting.low_stock_percent(company: company))
    current_stock_litres * 100 < capacity_litres * percent
  end

  # The only way stock changes. Call inside a transaction on a locked tank (`tank.lock!`).
  # quantity is signed: + adds stock, - removes it.
  def costing
    TankCosting.new(self)
  end

  def apply_movement!(quantity, kind:, source: nil, user: nil, occurred_at: Time.current, note: nil, unit_cost: nil)
    quantity = quantity.to_d
    new_stock = current_stock_litres + quantity
    raise StockError, "Not enough stock in #{label}: #{current_stock_litres.to_s('F')} L available" if new_stock.negative?
    raise StockError, "#{label} would overfill: only #{free_space_litres.to_s('F')} L free" if new_stock > capacity_litres

    update_column(:current_stock_litres, new_stock)
    stock_movements.create!(
      company_id: company_id, kind: kind, quantity_litres: quantity, balance_after_litres: new_stock,
      source: source, created_by: user, occurred_at: occurred_at, note: note, unit_cost: unit_cost
    )
  end

  private

  def capacity_not_below_stock
    return unless capacity_litres && current_stock_litres && capacity_litres < current_stock_litres

    errors.add(:capacity_litres, "can't be less than current stock (#{current_stock_litres.to_s('F')} L)")
  end
end
