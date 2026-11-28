require "rails_helper"

RSpec.describe "Dashboard" do
  let(:forecourt) { build_forecourt(stock: 1_000, capacity: 20_000, price: 250, nozzles: 1) }

  it "shows managers today's sales, low stock, open shifts and dues" do
    shift = open_shift(forecourt)
    Shifts::Close.call(shift: shift, closing_meters: { shift.nozzle_readings.first.id => "1100" }, cash_submitted: "24000", user: forecourt.attendant)
    open_shift(forecourt)

    sign_in(forecourt.manager)
    get root_path
    expect(response.body).to include("Rs 25,000.00")       # today's sales
    expect(response.body).to include("Low stock")          # 900 / 20,000
    expect(response.body).to include(forecourt.attendant.name)
    expect(response.body).to include("Rs 1,000.00")        # open staff due
  end

  it "shows attendants only their own shift" do
    shift = open_shift(forecourt)
    sign_in(forecourt.attendant)
    get root_path
    expect(response.body).to include("Your shift is open")
    expect(response.body).to include(shift_path(shift))
    expect(response.body).not_to include("Credit outstanding")
  end

  it "warns to close shifts when a new price starts tomorrow" do
    open_shift(forecourt)
    create(:fuel_price, station: forecourt.station, fuel_type: forecourt.fuel_type, price_per_litre: 270, effective_from: Time.zone.tomorrow)
    sign_in(forecourt.manager)
    get root_path
    expect(response.body).to include("Close open shifts at 12:00")
  end

  it "shows super admins platform totals" do
    sign_in(create(:user, :super_admin))
    get root_path
    expect(response.body).to include("Companies")
  end
end
