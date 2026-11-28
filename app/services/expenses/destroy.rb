module Expenses
  class Destroy < ApplicationService
    def initialize(expense:)
      @expense = expense
    end

    def call
      shift = @expense.shift
      with_transaction(@expense) do
        raise Failure, @expense.errors.full_messages.to_sentence unless @expense.destroy

        Shifts::Recalculate.call(shift) if shift&.closed?
        Result.ok(@expense)
      end
    rescue Shifts::Recalculate::SettledDueError => e
      Result.fail(@expense, [ e.message ])
    end
  end
end
