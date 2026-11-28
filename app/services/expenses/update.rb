# Corrects an expense; re-snapshots its shift if that shift is already closed.
module Expenses
  class Update < ApplicationService
    def initialize(expense:, attributes:)
      @expense = expense
      @attributes = attributes
    end

    def call
      @expense.assign_attributes(@attributes)
      with_transaction(@expense) do
        @expense.save!
        Shifts::Recalculate.call(@expense.shift) if @expense.shift&.closed?
        Result.ok(@expense)
      end
    rescue Shifts::Recalculate::SettledDueError => e
      Result.fail(@expense, [ e.message ])
    end
  end
end
