class FuelPrice < ApplicationRecord
  include StationScoped
  audited

  belongs_to :fuel_type
  belongs_to :created_by, class_name: "User"

  validates :price_per_litre, numericality: { greater_than: 0 }
  validates :effective_from, presence: true
  validates :effective_from, uniqueness: { scope: %i[station_id fuel_type_id], message: "already has a price for this fuel" }

  scope :recent_first, -> { order(effective_from: :desc, id: :desc) }

  # Latest price with effective_from <= date for the station and fuel type.
  def self.for(station:, fuel_type:, on: Time.zone.today)
    where(station: station, fuel_type: fuel_type).where(effective_from: ..on).order(effective_from: :desc).first
  end

  # Prices already in effect are history (shifts used them), so only future prices can be changed.
  def future?
    effective_from.present? && effective_from > Time.zone.today
  end
end
