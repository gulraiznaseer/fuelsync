class SupplierPaymentsController < ApplicationController
  load_and_authorize_resource :supplier, only: %i[new create]
  load_and_authorize_resource through: :supplier, only: %i[new create]
  load_and_authorize_resource only: %i[edit update destroy]

  def new
    @supplier_payment.paid_on ||= Time.zone.today
  end

  def create
    @supplier_payment.recorded_by = current_user
    if @supplier_payment.save
      redirect_to @supplier, notice: "Payment recorded."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @supplier_payment.update(supplier_payment_params)
      redirect_to @supplier_payment.supplier, notice: "Payment updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @supplier_payment.destroy!
    redirect_to @supplier_payment.supplier, notice: "Payment deleted.", status: :see_other
  end

  private

  def supplier_payment_params
    params.require(:supplier_payment).permit(:amount, :paid_on, :bank_reference, :notes)
  end
end
