class StockMovement < ApplicationRecord
  KINDS = %w[opening purchase sale dip_adjustment tank_return correction].freeze

  acts_as_tenant :company

  belongs_to :tank
  belongs_to :created_by, class_name: "User", optional: true
  belongs_to :source, polymorphic: true, optional: true

  enum :kind, KINDS.index_by(&:itself), validate: true

  validates :quantity_litres, :balance_after_litres, :occurred_at, presence: true

  scope :chronological, -> { order(:occurred_at, :id) }
  scope :recent_first, -> { order(occurred_at: :desc, id: :desc) }
  scope :between, ->(from, to) { where(occurred_at: from.beginning_of_day..to.end_of_day) }

  def readonly?
    persisted? # ledger rows are never edited; corrections add new rows
  end
end
