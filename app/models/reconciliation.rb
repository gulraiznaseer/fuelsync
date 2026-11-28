# Shift reconciliation: meter litres/amount vs recorded credit/card sales, and expected cash.
class Reconciliation
  Line = Data.define(:reading, :meter_litres, :meter_amount, :recorded_litres) do
    def nozzle = reading.nozzle

    # Recorded (credit + card) litres can never exceed what the meter dispensed.
    def flagged? = recorded_litres > meter_litres
    def difference_litres = meter_litres - recorded_litres
  end

  attr_reader :shift

  def initialize(shift)
    @shift = shift
  end

  def lines
    @lines ||= begin
      recorded = shift.sales.group(:nozzle_id).sum(:litres)
      shift.nozzle_readings.includes(nozzle: { tank: :fuel_type }).sort_by { |r| r.nozzle.name }.map do |reading|
        Line.new(reading: reading, meter_litres: reading.litres, meter_amount: reading.amount,
                 recorded_litres: recorded.fetch(reading.nozzle_id, 0.to_d))
      end
    end
  end

  def meter_litres = lines.sum(0.to_d, &:meter_litres)
  def meter_amount = lines.sum(0.to_d, &:meter_amount)
  def credit_amount = shift.sales.credit.sum(:amount)
  def card_amount = shift.sales.card.sum(:amount)
  def expense_amount = shift.expenses.sum(:amount)
  def tank_return_litres = shift.sales.credit.joins(:customer).where(customers: { system_kind: Customer::TANK_RETURN }).sum(:litres)
  def expected_cash = meter_amount - credit_amount - card_amount - expense_amount
  def flagged? = lines.any?(&:flagged?)

  def cash_difference(cash_submitted)
    cash_submitted.to_d - expected_cash
  end
end
