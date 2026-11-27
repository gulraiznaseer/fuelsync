class UsersController < ApplicationController
  load_and_authorize_resource except: %i[new create]

  def index
    users = @users.includes(:company, :station).ordered
    users = users.where(company: viewing_company) if viewing_company
    users = users.where("users.name ILIKE :q OR users.email_address ILIKE :q", q: "%#{User.sanitize_sql_like(params[:q])}%") if params[:q].present?
    @pagy, @users = pagy(users)
  end

  def show; end

  def new
    @user = User.new(default_attributes)
    @user.company_id = params[:company_id] if current_user.super_admin?
    authorize! :create, @user
  end

  def create
    @user = User.new(default_attributes.merge(user_params))
    authorize! :create, @user

    if @user.save
      redirect_to @user, notice: "User created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @user.update(user_params)
      redirect_to @user, notice: "User updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  # Starting values for a new user, based on who is creating it.
  def default_attributes
    case current_user.role
    when "super_admin" then { role: "admin" }
    when "admin" then { role: "attendant", company: current_user.company }
    when "manager" then { role: "attendant", company: current_user.company, station: current_user.station }
    else {}
    end
  end

  # Which fields each role may set. Company and station for managers come from the ability
  # conditions, so a manager can never move a user to another station.
  def user_params
    permitted = %i[name email_address phone password active]
    permitted += %i[company_id] if current_user.super_admin?
    permitted += %i[role station_id can_modify_records] if current_user.admin?
    permitted -= %i[role active can_modify_records company_id station_id] if @user&.id == current_user.id

    attrs = params.require(:user).permit(permitted)
    attrs.delete(:password) if attrs[:password].blank?
    attrs
  end
end
