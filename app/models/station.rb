class Station < ApplicationRecord
  acts_as_tenant :company
  audited

  has_many :users, dependent: :restrict_with_error
  has_many :tanks, dependent: :restrict_with_error
  has_many :fuel_purchases, dependent: :restrict_with_error
  has_many :nozzles, dependent: :restrict_with_error
  has_many :fuel_prices, dependent: :restrict_with_error
  has_many :card_machines, dependent: :restrict_with_error
  has_many :customers, dependent: :restrict_with_error
  has_many :shifts, dependent: :restrict_with_error
  has_many :expenses, dependent: :restrict_with_error
  has_many :month_closings, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { scope: :company_id, case_sensitive: false }
  validates :city, presence: true
  validate :within_company_station_limit, on: :create

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }

  private

  def within_company_station_limit
    return unless company&.station_limit_reached?

    errors.add(:base, "Station limit reached (#{company.max_stations}). Contact support to add more stations.")
  end
end
