require "rails_helper"

RSpec.describe "Shift flow" do
  let(:forecourt) { build_forecourt(price: 250, nozzles: 1) }
  let!(:customer) { create(:customer, station: forecourt.station, name: "Ali Transport") }

  it "attendant opens a shift, makes a credit sale, and closes with reconciliation", :js do
    sign_in(forecourt.attendant)
    click_link "Shifts"
    click_link "Open shift"

    check forecourt.nozzles.first.name, allow_label_click: true
    click_button "Open shift"
    within("[data-testid=review-modal]") { click_button "Confirm & save" }
    expect(page).to have_content("Shift opened")

    # Credit sale
    select forecourt.nozzles.first.name, from: "Nozzle", match: :prefer_exact
    select "Ali Transport", from: "Customer"
    fill_in "Vehicle no", with: "lea-1234"
    fill_in "Litres", with: "20"
    expect(page).to have_content("20.00 L × 250.00 = Rs 5,000.00")
    click_button "Record credit sale"
    within("[data-testid=review-modal]") { click_button "Confirm & save" }
    expect(page).to have_content("Credit sale recorded: 20.00 L · Rs 5,000.00")
    expect(page).to have_content("Ali Transport · LEA-1234")

    # Close: 100 L metered = 25,000; credit 5,000 → expected cash 20,000
    click_link "Close shift"
    fill_in forecourt.nozzles.first.name, with: "1100"
    fill_in "Cash handed over", with: "19800"
    click_button "Close shift"
    within("[data-testid=review-modal]") { click_button "Confirm & save" }

    expect(page).to have_content("Cash short by Rs 200.00")
    expect(page).to have_content("Expected cash")
    expect(page).to have_content("Rs 20,000.00")
    expect(forecourt.tank.reload.current_stock_litres).to eq(9_900)
    expect(StaffDue.last.amount).to eq(200)
  end
end
