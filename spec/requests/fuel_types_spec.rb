require "rails_helper"

RSpec.describe "Fuel types" do
  it "lets super admin manage the global list" do
    sign_in(create(:user, :super_admin))
    post fuel_types_path, params: { fuel_type: { name: "Hi-Octane", unit: "litre" } }
    expect(FuelType.find_by(name: "Hi-Octane")).to be_present
  end

  it "blocks admins from changing fuel types" do
    sign_in(create(:user, :admin))
    post fuel_types_path, params: { fuel_type: { name: "Hi-Octane" } }
    expect(FuelType.count).to eq(0)
  end
end
