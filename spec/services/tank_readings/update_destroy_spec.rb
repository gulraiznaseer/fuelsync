require "rails_helper"

RSpec.describe "TankReadings::Update and Destroy" do
  let(:tank) { create(:tank, capacity_litres: 10_000, stock: 5_000) }
  let(:user) { create(:user, :admin, company: tank.company) }
  let!(:reading) { TankReadings::Record.call(reading: TankReading.new(tank_id: tank.id, dip_litres: 4_900), user: user).record }

  it "moves stock by the change in the dip when corrected" do
    result = TankReadings::Update.call(reading: reading, attributes: { dip_litres: 4_950 }, user: user)
    expect(result).to be_success
    expect(reading.reload).to have_attributes(dip_litres: 4_950, book_litres: 5_000)
    expect(tank.reload.current_stock_litres).to eq(4_950)
  end

  it "ignores attempts to change the book figure" do
    TankReadings::Update.call(reading: reading, attributes: { dip_litres: 4_900, book_litres: 1 }, user: user)
    expect(reading.reload.book_litres).to eq(5_000)
  end

  it "reverses the adjustment when deleted" do
    result = TankReadings::Destroy.call(reading: reading, user: user)
    expect(result).to be_success
    expect(tank.reload.current_stock_litres).to eq(5_000)
    expect(TankReading.exists?(reading.id)).to be false
  end
end
