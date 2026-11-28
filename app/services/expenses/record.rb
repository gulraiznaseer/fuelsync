# Records an expense. One paid from shift cash must use an open shift (it lowers that shift's expected cash).
# Idempotent on client_uuid.
module Expenses
  class Record < ApplicationService
    def initialize(expense:, user:)
      @expense = expense
      @expense.recorded_by = user
    end

    def call
      if @expense.client_uuid.present? && (existing = Expense.find_by(client_uuid: @expense.client_uuid))
        return Result.ok(existing)
      end
      return Result.fail(@expense, [ "That shift is already closed" ]) if @expense.shift&.closed?

      with_transaction(@expense) do
        @expense.save!
        Result.ok(@expense)
      end
    end
  end
end
