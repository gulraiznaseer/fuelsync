require "rails_helper"

RSpec.describe "Credit customer flow" do
  let(:forecourt) { build_forecourt(price: 250, nozzles: 1) }
  let!(:customer) { create(:customer, station: forecourt.station, name: "City Taxi") }

  it "a credit sale shows on the customer's account and a payment reduces the balance" do
    shift = open_shift(forecourt)
    Sales::Record.call(shift: shift, attributes: { nozzle_id: forecourt.nozzles.first.id, payment_method: "credit", customer_id: customer.id, litres: "40" },
                       user: forecourt.attendant)

    sign_in(forecourt.manager)
    click_link "Customers"
    expect(page).to have_content("Rs 10,000.00")
    click_link "City Taxi"
    expect(page).to have_content("40.00 L")

    click_link "Record payment"
    fill_in "Amount", with: "4000"
    select "Bank transfer", from: "Method"
    fill_in "Reference", with: "IBFT-889"
    click_button "Save" # rack_test has no JS, so the review modal is skipped
    expect(page).to have_content("Payment of Rs 4,000.00 recorded")
    expect(page).to have_content("Rs 6,000.00")
  end
end
