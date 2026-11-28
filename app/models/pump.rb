class Pump < ApplicationRecord
  include StationScoped
  audited

  has_many :nozzles, dependent: :restrict_with_error

  enum :status, { active: "active", inactive: "inactive" }, validate: true

  validates :label, presence: true, uniqueness: { scope: :station_id, case_sensitive: false }

  scope :ordered, -> { order(:label) }
end
