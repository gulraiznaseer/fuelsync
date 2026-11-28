class FuelType < ApplicationRecord
  audited

  has_many :tanks, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :unit, presence: true

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }
end
