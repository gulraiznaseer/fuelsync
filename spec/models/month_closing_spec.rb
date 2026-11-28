require "rails_helper"

RSpec.describe MonthClosing do
  let(:station) { create(:station) }
  let(:admin) { create(:user, :admin, company: station.company) }
  let(:last_month) { Time.zone.today.prev_month.beginning_of_month }

  it { is_expected.to belong_to(:station) }
  it { is_expected.to belong_to(:closed_by).class_name("User") }

  it "can't close a month that hasn't ended" do
    closing = build(:month_closing, station: station, month: Time.zone.today)
    expect(closing).not_to be_valid
    expect(closing.errors[:month]).to include("hasn't ended yet")
  end

  it "can't close while a shift from that month is open" do
    create(:shift, station: station, started_at: last_month + 3.days, price_date: last_month + 3.days)
    expect(build(:month_closing, station: station, month: last_month)).not_to be_valid
  end

  it "closes once per station and month" do
    MonthClosing.close!(station: station, month: last_month + 10.days, user: admin)
    expect(MonthClosing.closed?(station, last_month + 20.days)).to be true
    expect(MonthClosing.closed?(create(:station), last_month)).to be false
    expect { MonthClosing.close!(station: station, month: last_month, user: admin) }.to raise_error(ActiveRecord::RecordInvalid)
  end

  it "reopens only with a reason, and logs it" do
    closing = MonthClosing.close!(station: station, month: last_month, user: admin)
    expect { closing.reopen!(reason: "") }.to raise_error(ActiveRecord::RecordInvalid)
    closing.reopen!(reason: "Missed a purchase")
    expect(MonthClosing.closed?(station, last_month)).to be false
    expect(Audited::Audit.where(auditable_type: "MonthClosing", action: "destroy").last.comment).to eq("Reopened: Missed a purchase")
  end

  describe "locking records" do
    let(:tank) { create(:tank, station: station, capacity_litres: 50_000) }
    let!(:purchase) { create(:fuel_purchase, tank: tank, purchased_on: last_month + 5.days) }

    before { MonthClosing.close!(station: station, month: last_month, user: admin) }

    it "blocks creating records dated in the closed month" do
      expect(build(:fuel_purchase, tank: tank, purchased_on: last_month + 6.days)).not_to be_valid
      expect(build(:expense, station: station, spent_on: last_month + 6.days)).not_to be_valid
      expect(build(:fuel_purchase, tank: tank, purchased_on: Time.zone.today)).to be_valid
    end

    it "blocks editing and deleting, even for admins" do
      expect(purchase.update(notes: "late")).to be false
      expect(purchase.errors.full_messages.join).to include("month is closed")
      expect(purchase.destroy).to be false
      expect(Purchases::Destroy.call(purchase: purchase, user: admin)).to be_failure
    end

    it "blocks moving a record out of the closed month" do
      expect(purchase.update(purchased_on: Time.zone.today)).to be false
    end

    it "locks supplier payments only when every active station has closed the month" do
      other = create(:station, company: station.company)
      payment = build(:supplier_payment, supplier: create(:supplier, company: station.company), paid_on: last_month + 1.day)
      expect(payment).to be_valid
      MonthClosing.close!(station: other, month: last_month, user: admin)
      expect(payment).not_to be_valid
    end
  end
end
