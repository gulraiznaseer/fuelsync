# Business settings. A row with company_id NULL is the platform default (super admin);
# a row with a company_id overrides it for that company (company admin).
# Lookup order: company override -> platform default -> DEFINITIONS default.
class Setting < ApplicationRecord
  DATE_FORMATS = { "%d-%m-%Y" => "28-11-2026", "%d/%m/%Y" => "28/11/2026", "%Y-%m-%d" => "2026-11-28" }.freeze

  DEFINITIONS = {
    "currency_symbol" => { label: "Currency symbol", default: "Rs" },
    "time_zone" => { label: "Time zone", default: "Asia/Karachi" },
    "date_format" => { label: "Date format", default: "%d-%m-%Y" },
    "low_stock_percent" => { label: "Low stock warning (%)", default: "20" }
  }.freeze

  audited

  belongs_to :company, optional: true

  validates :key, inclusion: { in: DEFINITIONS.keys }
  validates :key, uniqueness: { scope: :company_id }
  validates :value, presence: true
  validate :value_format

  scope :platform, -> { where(company_id: nil) }

  def self.get(key, company: Current.company)
    key = key.to_s
    raise ArgumentError, "Unknown setting #{key}" unless DEFINITIONS.key?(key)

    rows = where(key: key, company_id: [ nil, company&.id ].uniq).to_a
    (rows.find(&:company_id) || rows.first)&.value || DEFINITIONS.fetch(key)[:default]
  end

  def self.low_stock_percent(company: Current.company)
    get(:low_stock_percent, company: company).to_i
  end

  # Saves a hash of key => value for a scope (company or platform). Blank values remove the override.
  def self.save_all(values, company: nil)
    transaction do
      values.to_h.each do |key, value|
        next unless DEFINITIONS.key?(key.to_s)

        setting = find_or_initialize_by(company: company, key: key.to_s)
        if value.blank?
          setting.destroy! if setting.persisted?
        else
          setting.update!(value: value.to_s.strip)
        end
      end
    end
  end

  private

  def value_format
    case key
    when "time_zone"
      errors.add(:value, "is not a valid time zone") unless ActiveSupport::TimeZone[value.to_s]
    when "date_format"
      errors.add(:value, "is not a supported date format") unless DATE_FORMATS.key?(value)
    when "low_stock_percent"
      errors.add(:value, "must be between 1 and 99") unless value.to_s.match?(/\A\d+\z/) && value.to_i.between?(1, 99)
    end
  end
end
