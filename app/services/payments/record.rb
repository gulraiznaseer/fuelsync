# Records money received from a credit customer. Idempotent on client_uuid.
module Payments
  class Record < ApplicationService
    def initialize(payment:, user:)
      @payment = payment
      @payment.received_by = user
    end

    def call
      if @payment.client_uuid.present? && (existing = Payment.find_by(client_uuid: @payment.client_uuid))
        return Result.ok(existing)
      end

      with_transaction(@payment) do
        @payment.save!
        Result.ok(@payment)
      end
    end
  end
end
