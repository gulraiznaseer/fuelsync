# Role permissions. Tenant (company) isolation is also enforced by acts_as_tenant,
# so conditions here mainly add station scoping and role limits.
class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user&.can_sign_in?

    send(:"#{user.role}_abilities", user)

    can :read, User, id: user.id
    can :update_password, User, id: user.id
    # Records that are deactivated instead of deleted.
    cannot :destroy, [ Company, Station, User ]
  end

  private

  # Platform owner: manages companies and their admins; read-only on company data.
  def super_admin_abilities(_user)
    can :read, :all
    can :manage, Company
    can [ :create, :update ], User, role: "admin"
    can :manage, Setting, company_id: nil
  end

  # Company owner: everything in their company.
  def admin_abilities(user)
    can :show, Company, id: user.company_id
    can :manage, Station, company_id: user.company_id
    can [ :read, :create, :update ], User, company_id: user.company_id, role: %w[admin manager attendant]
    can :manage, Setting, company_id: user.company_id
  end

  # Runs one station; manages its attendants.
  def manager_abilities(user)
    can :read, Station, id: user.station_id
    can :read, User, station_id: user.station_id
    can [ :create, :update ], User, company_id: user.company_id, station_id: user.station_id, role: "attendant"
  end

  def attendant_abilities(user)
    can :read, Station, id: user.station_id
  end
end
