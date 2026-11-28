# Role permissions. Tenant (company) isolation is also enforced by acts_as_tenant,
# so conditions here mainly add station scoping and role limits.
class Ability
  include CanCan::Ability

  def initialize(user)
    return unless user&.can_sign_in?

    send(:"#{user.role}_abilities", user)

    can :read, User, id: user.id
    can :read, FuelType
    # Master records are deactivated instead of deleted.
    cannot :destroy, [ Company, Station, User, FuelType, Supplier, Tank ]
    # Saved transactions are edited/deleted only by users allowed to modify records.
    cannot [ :update, :destroy ], [ FuelPurchase, TankReading, SupplierPayment ] unless user.can_modify_records?
  end

  private

  # Platform owner: manages companies and their admins; read-only on company data.
  def super_admin_abilities(_user)
    can :read, :all
    can :manage, Company
    can [ :create, :update ], User, role: "admin"
    can :manage, Setting, company_id: nil
    can :manage, FuelType
  end

  # Company owner: everything in their company.
  def admin_abilities(user)
    can :show, Company, id: user.company_id
    can :manage, Station, company_id: user.company_id
    can [ :read, :create, :update ], User, company_id: user.company_id, role: %w[admin manager attendant]
    can :manage, Setting, company_id: user.company_id
    can :manage, [ Supplier, SupplierPayment ], company_id: user.company_id
    can :manage, [ Tank, FuelPurchase, TankReading ], company_id: user.company_id
    can :read, StockMovement, company_id: user.company_id
  end

  # Runs one station; manages its attendants.
  def manager_abilities(user)
    can :read, Station, id: user.station_id
    can :read, User, station_id: user.station_id
    can [ :create, :update ], User, company_id: user.company_id, station_id: user.station_id, role: "attendant"
    can [ :read, :create ], Supplier, company_id: user.company_id
    can :read, SupplierPayment, company_id: user.company_id
    can [ :read, :create, :update ], Tank, station_id: user.station_id
    can :manage, FuelPurchase, station_id: user.station_id
    can :manage, TankReading, tank: { station_id: user.station_id }
    can :read, StockMovement, tank: { station_id: user.station_id }
  end

  def attendant_abilities(user)
    can :read, Station, id: user.station_id
    can :read, Tank, station_id: user.station_id
  end
end
