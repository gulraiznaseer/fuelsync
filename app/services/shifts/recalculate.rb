# Re-snapshots a closed shift's totals after a sale was edited or deleted, and keeps the
# attendant's shortage due in step. Blocked if that due was already settled.
module Shifts
  class Recalculate
    class SettledDueError < StandardError; end

    def self.call(shift) = new(shift).call

    def initialize(shift)
      @shift = shift
    end

    def call
      return if @shift.open?

      rec = Reconciliation.new(@shift)
      difference = rec.cash_difference(@shift.cash_submitted)
      @shift.update!(credit_amount: rec.credit_amount, card_amount: rec.card_amount, expense_amount: rec.expense_amount,
                     expected_cash: rec.expected_cash, cash_difference: difference)
      sync_due(difference)
    end

    private

    def sync_due(difference)
      due = @shift.staff_due
      raise SettledDueError, "This shift's shortage was already settled; adjust it manually" if due && !due.open?

      if difference.negative?
        due ? due.update!(amount: -difference) : StaffDue.create!(station: @shift.station, user: @shift.user, shift: @shift,
                                                                  amount: -difference, note: "Cash short on shift ##{@shift.id}")
      elsif due
        due.destroy!
      end
    end
  end
end
