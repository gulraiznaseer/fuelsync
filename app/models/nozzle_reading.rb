class NozzleReading < ApplicationRecord
  acts_as_tenant :company
  audited

  belongs_to :shift
  belongs_to :nozzle

  validates :opening_meter, numericality: { greater_than_or_equal_to: 0 }
  validates :rate_per_litre, numericality: { greater_than: 0 }
  validates :closing_meter, numericality: { greater_than_or_equal_to: :opening_meter, message: "must be at least the opening meter" },
                            allow_nil: true, if: :opening_meter
  validates :nozzle_id, uniqueness: { scope: :shift_id }

  before_validation { self.company = shift.station&.company if shift }

  scope :open, -> { where(closing_meter: nil) }

  def litres
    return 0.to_d unless closing_meter

    closing_meter - opening_meter
  end

  def amount
    (litres * rate_per_litre).round(2)
  end
end
