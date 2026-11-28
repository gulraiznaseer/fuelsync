class CardMachine < ApplicationRecord
  include StationScoped
  audited

  has_many :sales, dependent: :restrict_with_error

  validates :bank_name, presence: true
  validates :terminal_id, presence: true, uniqueness: { scope: :station_id, case_sensitive: false }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:bank_name, :terminal_id) }

  def name
    "#{bank_name} (#{terminal_id})"
  end
end
