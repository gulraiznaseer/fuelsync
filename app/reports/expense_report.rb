# Expenses for a period: totals by category, and by day.
class ExpenseReport < BaseReport
  def scope
    Expense.where(station: stations, spent_on: from..to)
  end

  def by_category
    @by_category ||= scope.joins(:expense_category).group("expense_categories.name").order("expense_categories.name").sum(:amount)
  end

  def by_day
    @by_day ||= scope.group(:spent_on).order(:spent_on).sum(:amount)
  end

  def from_shift_cash
    scope.where.not(shift_id: nil).sum(:amount)
  end

  def total
    by_category.values.sum(0.to_d)
  end

  private

  def csv_headers = [ "Date", "Station", "Category", "Amount", "Paid from shift cash", "Description", "Recorded by" ]

  def csv_rows
    scope.includes(:station, :expense_category, :recorded_by).order(:spent_on, :id).map do |e|
      [ e.spent_on.iso8601, e.station.name, e.expense_category.name, decimal(e.amount), e.from_shift_cash? ? "yes" : "no", e.description, e.recorded_by.name ]
    end
  end
end
