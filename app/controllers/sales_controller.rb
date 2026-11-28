class SalesController < ApplicationController
  load_and_authorize_resource :shift, only: :create
  load_and_authorize_resource except: :create

  def create
    sale_attrs = sale_params.to_h
    sale_attrs[:customer_id] = Customer.tank_return_for(@shift.station).id if params[:tank_return].present?
    sale_attrs[:payment_method] = "credit" if params[:tank_return].present?
    authorize! :create, Sale.new(shift: @shift)

    result = Sales::Record.call(shift: @shift, attributes: sale_attrs, user: current_user)
    if result.success?
      sale = result.record
      redirect_to shift_path(@shift, method: sale.payment_method),
                  notice: "#{sale.tank_return? ? 'Tank return' : sale.payment_method.capitalize + ' sale'} recorded: #{helpers.litres(sale.litres)} · #{helpers.money(sale.amount)}."
    else
      redirect_to shift_path(@shift, method: sale_attrs[:payment_method]), alert: result.errors.to_sentence
    end
  end

  def edit; end

  def update
    result = Sales::Update.call(sale: @sale, attributes: sale_params, user: current_user)
    if result.success?
      redirect_to @sale.shift, notice: "Sale updated."
    else
      flash.now[:alert] = result.errors.to_sentence
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    result = Sales::Destroy.call(sale: @sale, user: current_user)
    if result.success?
      redirect_to @sale.shift, notice: "Sale deleted.", status: :see_other
    else
      redirect_to @sale.shift, alert: result.errors.to_sentence, status: :see_other
    end
  end

  private

  def sale_params
    params.require(:sale).permit(:client_uuid, :nozzle_id, :payment_method, :customer_id, :card_machine_id,
                                 :litres, :amount, :vehicle_number, :invoice_number, :batch_number)
  end
end
