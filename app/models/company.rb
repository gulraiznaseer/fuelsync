class Company < ApplicationRecord
  audited

  has_many :stations, dependent: :restrict_with_error
  has_many :users, dependent: :restrict_with_error
  has_many :settings, dependent: :destroy

  after_create { ExpenseCategory.create_defaults_for!(self) }

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :max_stations, numericality: { only_integer: true, greater_than_or_equal_to: 1 }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }

  def station_limit_reached?
    stations.count >= max_stations
  end
end
