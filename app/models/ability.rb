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
    cannot :destroy, [ Company, Station, User, FuelType, Supplier, Tank, Nozzle, CardMachine, Customer, ExpenseCategory ]
    # Saved transactions are edited/deleted only by users allowed to modify records.
    cannot [ :update, :destroy ], [ FuelPurchase, TankReading, SupplierPayment, Sale, Payment, Expense ] unless user.can_modify_records?
    # Prices already in effect were used by shifts; only future prices can change.
    cannot [ :update, :destroy ], FuelPrice do |price|
      !price.future?
    end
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
    can :manage, [ FuelPrice, Nozzle, CardMachine, Customer, Payment, Sale, StaffDue ], company_id: user.company_id
    can %i[read create close], Shift, company_id: user.company_id
    can :manage, [ Expense, ExpenseCategory, MonthClosing ], company_id: user.company_id
    can :read, :reports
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
    can :manage, [ FuelPrice, Nozzle, CardMachine ], station_id: user.station_id
    can %i[read create update], Customer, station_id: user.station_id
    can :manage, Payment, customer: { station_id: user.station_id }
    can %i[read create close], Shift, station_id: user.station_id
    can :manage, Sale, shift: { station_id: user.station_id }
    can %i[read settle], StaffDue, station_id: user.station_id
    can :manage, Expense, station_id: user.station_id
    can :read, ExpenseCategory, company_id: user.company_id
    can :read, MonthClosing, station_id: user.station_id
    can :read, :reports
  end

  # Attendants work their own shifts only.
  def attendant_abilities(user)
    can :read, Station, id: user.station_id
    can :read, Tank, station_id: user.station_id
    can :read, [ Nozzle, FuelPrice ], station_id: user.station_id
    can :read, Customer, station_id: user.station_id
    can %i[read create close], Shift, user_id: user.id
    can :read, Sale, shift: { user_id: user.id }
    can :create, Sale, shift: { user_id: user.id, ended_at: nil }
    can :update, Sale, shift: { user_id: user.id } # only effective if granted can_modify_records
    can :read, StaffDue, user_id: user.id
    # Only expenses paid from their own open shift's cash.
    can :create, Expense, shift: { user_id: user.id, ended_at: nil }
    can :read, Expense, shift: { user_id: user.id }
    can :read, ExpenseCategory, company_id: user.company_id
  end
end
