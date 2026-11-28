class SuppliersController < ApplicationController
  load_and_authorize_resource

  def index
    @pagy, @suppliers = pagy(@suppliers.ordered)
    @balances = Supplier.balances
  end

  def show
    @purchases = @supplier.fuel_purchases.includes(:station, tank: :fuel_type).recent_first.limit(50)
    @payments = @supplier.supplier_payments.includes(:recorded_by).recent_first.limit(50)
  end

  def new; end

  def create
    if @supplier.save
      redirect_to @supplier, notice: "Supplier created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @supplier.update(supplier_params)
      redirect_to @supplier, notice: "Supplier updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def supplier_params
    params.require(:supplier).permit(:name, :phone, :address, :active)
  end
end
