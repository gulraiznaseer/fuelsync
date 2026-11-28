class CustomersController < ApplicationController
  include StationContext

  load_and_authorize_resource except: :create

  def index
    customers = @customers.includes(:station).ordered
    customers = customers.where(station: current_station) if current_station
    customers = customers.where("customers.name ILIKE :q OR customers.phone ILIKE :q", q: "%#{Customer.sanitize_sql_like(params[:q])}%") if params[:q].present?
    @balances = Customer.balances
    @pagy, @customers = pagy(customers)
  end

  def show
    @sales = @customer.sales.credit.includes(nozzle: { tank: :fuel_type }).recent_first.limit(100)
    @payments = @customer.payments.includes(:received_by).recent_first.limit(100)
  end

  def new
    @customer.station ||= current_station
  end

  def create
    @customer = Customer.new(customer_params)
    @customer.station = current_user.station if current_user.station_role?
    authorize! :create, @customer

    if @customer.save
      redirect_to @customer, notice: "Customer added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @customer.update(customer_params.except(:station_id))
      redirect_to @customer, notice: "Customer updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def customer_params
    params.require(:customer).permit(:station_id, :name, :phone, :address, :active)
  end
end
