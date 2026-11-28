class ExpenseCategory < ApplicationRecord
  DEFAULTS = [ "Driver tips", "Shipping", "Electricity", "Solar", "Salaries & wages", "Tea & food", "Repairs", "Other" ].freeze

  acts_as_tenant :company
  audited

  has_many :expenses, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: { scope: :company_id, case_sensitive: false }

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }

  def self.create_defaults_for!(company)
    DEFAULTS.each { |name| unscoped.find_or_create_by!(company: company, name: name) }
  end
end
