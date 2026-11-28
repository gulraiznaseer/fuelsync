require "rails_helper"

RSpec.describe "Expenses paid from shift cash" do
  let(:forecourt) { build_forecourt(price: 250, nozzles: 1) }
  let(:shift) { open_shift(forecourt) }
  let(:category) { ExpenseCategory.find_by!(company: forecourt.station.company, name: "Tea & food") }
  let(:admin) { create(:user, :admin, company: forecourt.station.company) }

  def record(amount)
    Expenses::Record.call(expense: Expense.new(shift: shift, station: forecourt.station, expense_category: category, amount: amount), user: forecourt.attendant)
  end

  def close(cash)
    Shifts::Close.call(shift: shift, closing_meters: { shift.nozzle_readings.first.id => "1100" }, cash_submitted: cash, user: forecourt.attendant)
  end

  it "lowers expected cash so the attendant isn't short" do
    record(500)
    close(24_500) # 100 L × 250 = 25,000 − 500 tea
    expect(shift.reload).to have_attributes(expense_amount: 500, expected_cash: 24_500, cash_difference: 0)
    expect(StaffDue.count).to eq(0)
  end

  it "can't be added to a closed shift" do
    close(25_000)
    expect(record(100)).to be_failure
  end

  it "re-snapshots the shift when corrected later" do
    expense = record(500).record
    close(24_500)
    Expenses::Update.call(expense: expense, attributes: { amount: 300 })
    expect(shift.reload).to have_attributes(expected_cash: 24_700, cash_difference: -200)
    expect(shift.staff_due.amount).to eq(200)

    Expenses::Destroy.call(expense: expense.reload)
    expect(shift.reload.cash_difference).to eq(-500)
  end

  it "is idempotent on client_uuid" do
    uuid = SecureRandom.uuid
    2.times do
      Expenses::Record.call(expense: Expense.new(shift: shift, station: forecourt.station, expense_category: category, amount: 100, client_uuid: uuid), user: forecourt.attendant)
    end
    expect(Expense.count).to eq(1)
  end
end
