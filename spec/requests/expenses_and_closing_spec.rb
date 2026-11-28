require "rails_helper"

RSpec.describe "Expenses, month closing and profit" do
  let(:forecourt) { build_forecourt(price: 250, nozzles: 1) }
  let(:station) { forecourt.station }
  let(:category) { ExpenseCategory.find_by!(company: station.company, name: "Electricity") }
  let(:admin) { create(:user, :admin, company: station.company) }
  let(:last_month) { Time.zone.today.prev_month.beginning_of_month }
  let(:expense_params) { { expense: { expense_category_id: category.id, amount: "48500", spent_on: Time.zone.today.iso8601, description: "LESCO", client_uuid: SecureRandom.uuid } } }

  context "as manager" do
    before { sign_in(forecourt.manager) }

    it "records an office expense for its station" do
      post expenses_path, params: expense_params
      expect(Expense.last).to have_attributes(station: station, amount: 48_500, shift: nil)
    end

    it "cannot close months" do
      post month_closings_path, params: { station_id: station.id, month: last_month.iso8601 }
      expect(MonthClosing.count).to eq(0)
    end

    it "opens the profit and expense reports" do
      get profit_reports_path
      expect(response).to have_http_status(:ok)
      get expenses_reports_path(format: :csv)
      expect(response.media_type).to eq("text/csv")
    end
  end

  context "as attendant" do
    before { sign_in(forecourt.attendant) }

    it "records an expense from its own shift cash" do
      shift = open_shift(forecourt)
      post expenses_path, params: { expense: { shift_id: shift.id, expense_category_id: category.id, amount: "300", client_uuid: SecureRandom.uuid } }
      expect(shift.expenses.sum(:amount)).to eq(300)
    end

    it "cannot record office expenses or expenses on someone else's shift" do
      post expenses_path, params: expense_params
      other_shift = open_shift(forecourt, user: create(:user, :attendant, station: station))
      post expenses_path, params: { expense: { shift_id: other_shift.id, expense_category_id: category.id, amount: "300" } }
      expect(Expense.count).to eq(0)
    end

    it "cannot open the profit report" do
      get profit_reports_path
      expect(response).to redirect_to(root_path)
    end
  end

  context "as admin" do
    before { sign_in(admin) }

    it "closes and reopens a month" do
      post month_closings_path, params: { station_id: station.id, month: last_month.iso8601 }
      closing = MonthClosing.last
      expect(closing).to have_attributes(station: station, month: last_month, closed_by: admin)

      delete month_closing_path(closing), params: { reason: "" }
      expect(MonthClosing.exists?(closing.id)).to be true
      delete month_closing_path(closing), params: { reason: "Late PSO invoice" }
      expect(MonthClosing.exists?(closing.id)).to be false
    end

    it "cannot edit an expense in a closed month" do
      expense = create(:expense, station: station, spent_on: last_month + 2.days)
      MonthClosing.close!(station: station, month: last_month, user: admin)
      patch expense_path(expense), params: { expense: { amount: "1" } }
      expect(expense.reload.amount).to eq(1_500)
      expect(response.body).to include("month is closed")
    end

    it "manages expense categories" do
      post expense_categories_path, params: { expense_category: { name: "Generator diesel" } }
      expect(ExpenseCategory.find_by(name: "Generator diesel")).to be_present
    end
  end
end
