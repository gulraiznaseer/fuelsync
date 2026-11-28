class FuelPurchasesController < ApplicationController
  include DateRangeFilter

  load_and_authorize_resource except: %i[new create]

  def index
    purchases = @fuel_purchases.includes(:station, :supplier, tank: :fuel_type).between(date_from, date_to).recent_first
    purchases = purchases.where(station_id: params[:station_id]) if params[:station_id].present?
    @totals = purchases.reorder(nil).pick(Arel.sql("SUM(received_litres), SUM(total_amount + COALESCE(freight_amount, 0))"))
    @pagy, @fuel_purchases = pagy(purchases)
  end

  def show; end

  def new
    @fuel_purchase = FuelPurchase.new(purchased_on: Time.zone.today, tank_id: params[:tank_id])
    authorize! :create, FuelPurchase
  end

  def create
    @fuel_purchase = Purchases::Create.build(purchase_params)
    authorize! :create, @fuel_purchase

    result = Purchases::Create.call(purchase: @fuel_purchase, user: current_user)
    if result.success?
      redirect_to @fuel_purchase, notice: "Purchase recorded. #{helpers.litres(@fuel_purchase.received_litres)} added to #{@fuel_purchase.tank.label}."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    authorize_target_tank!
    result = Purchases::Update.call(purchase: @fuel_purchase, attributes: purchase_params, user: current_user)
    if result.success?
      redirect_to @fuel_purchase, notice: "Purchase updated. Stock adjusted."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    result = Purchases::Destroy.call(purchase: @fuel_purchase, user: current_user)
    if result.success?
      redirect_to fuel_purchases_path, notice: "Purchase deleted. Stock adjusted.", status: :see_other
    else
      redirect_to @fuel_purchase, alert: result.errors.to_sentence, status: :see_other
    end
  end

  private

  # Moving a purchase to another tank also needs permission on that tank's station.
  def authorize_target_tank!
    tank_id = purchase_params[:tank_id]
    return if tank_id.blank? || tank_id.to_i == @fuel_purchase.tank_id

    tank = Tank.find(tank_id)
    authorize! :update, FuelPurchase.new(station: tank.station, company_id: tank.company_id)
  end

  def purchase_params
    params.require(:fuel_purchase).permit(:tank_id, :supplier_id, :invoice_number, :invoice_litres, :received_litres,
                                          :rate_per_litre, :freight_amount, :purchased_on, :notes)
  end
end
