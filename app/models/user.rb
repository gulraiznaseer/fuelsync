class User < ApplicationRecord
  STATION_ROLES = %w[manager attendant].freeze

  audited except: :password_digest

  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :shifts, dependent: :restrict_with_error
  has_many :staff_dues, dependent: :restrict_with_error
  belongs_to :company, optional: true
  belongs_to :station, optional: true

  enum :role, { super_admin: "super_admin", admin: "admin", manager: "manager", attendant: "attendant" }, validate: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  validates :name, presence: true
  validates :email_address, presence: true, uniqueness: true, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :company, presence: true, unless: :super_admin?
  validates :station, presence: true, if: :station_role?
  validate :station_belongs_to_company

  before_validation :clear_scope_for_role

  scope :active, -> { where(active: true) }
  scope :ordered, -> { order(:name) }

  def station_role?
    role.in?(STATION_ROLES)
  end

  # Inactive users, or users of an inactive company, cannot sign in.
  def can_sign_in?
    active? && (super_admin? || company&.active?)
  end

  def can_modify_records?
    super_admin? ? false : (admin? || self[:can_modify_records])
  end

  private

  def clear_scope_for_role
    self.company = nil if super_admin?
    self.station = nil unless station_role?
    self.can_modify_records = false if super_admin?
  end

  def station_belongs_to_company
    return unless station && company && station.company_id != company_id

    errors.add(:station, "must belong to the same company")
  end
end
