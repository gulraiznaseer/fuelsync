class PaymentsController < ApplicationController
  load_and_authorize_resource :customer, only: %i[new create]
  load_and_authorize_resource through: :customer, only: %i[new create]
  load_and_authorize_resource only: %i[edit update destroy]

  def new
    @payment.paid_on ||= Time.zone.today
    @payment.client_uuid = SecureRandom.uuid
  end

  def create
    result = Payments::Record.call(payment: @payment, user: current_user)
    if result.success?
      redirect_to @customer, notice: "Payment of #{helpers.money(result.record.amount)} recorded."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @payment.update(payment_params.except(:client_uuid))
      redirect_to @payment.customer, notice: "Payment updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @payment.destroy!
    redirect_to @payment.customer, notice: "Payment deleted.", status: :see_other
  end

  private

  def payment_params
    params.require(:payment).permit(:amount, :paid_on, :payment_method, :reference, :notes, :client_uuid)
  end
end
