require "rails_helper"

RSpec.describe "Recording a fuel purchase" do
  let(:station) { create(:station, name: "Ravi Road") }
  let(:manager) { create(:user, :manager, station: station) }
  let!(:tank) { create(:tank, station: station, label: "Tank 1", fuel_type: create(:fuel_type, name: "Petrol"), capacity_litres: 20_000, stock: 2_000) }
  let!(:supplier) { create(:supplier, company: station.company, name: "PSO") }

  it "manager records a delivery, reviews it, and stock increases", :js do
    sign_in(manager)
    click_link "Purchases"
    click_link "Record purchase"

    select "Tank 1 (Petrol)", from: "Tank"
    select "PSO", from: "Supplier"
    fill_in "Invoice number", with: "PSO-7781"
    fill_in "Invoice litres", with: "10000"
    fill_in "Received litres", with: "9980"
    fill_in "Rate per litre", with: "265.50"
    expect(page).to have_content("2,655,000.00")

    click_button "Save"
    within("[data-testid=review-modal]") do
      expect(page).to have_content("PSO-7781")
      click_button "Confirm & save"
    end

    expect(page).to have_content("Purchase recorded")
    expect(page).to have_content("20.000 L")
    expect(tank.reload.current_stock_litres).to eq(11_980)

    visit tank_path(tank)
    expect(page).to have_content("Purchase")
    expect(page).to have_content("11,980.000 L")
  end
end
