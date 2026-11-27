require "rails_helper"

RSpec.describe "Settings" do
  let(:company) { create(:company) }

  it "lets super admin set platform defaults" do
    sign_in(create(:user, :super_admin))
    patch settings_path, params: { settings: { low_stock_percent: "25" } }
    expect(Setting.platform.find_by(key: "low_stock_percent").value).to eq("25")
  end

  it "lets admin override settings for its company only" do
    sign_in(create(:user, :admin, company: company))
    patch settings_path, params: { settings: { low_stock_percent: "30" } }
    expect(Setting.get(:low_stock_percent, company: company)).to eq("30")
    expect(Setting.get(:low_stock_percent, company: create(:company))).to eq("20")
  end

  it "shows errors for invalid values" do
    sign_in(create(:user, :admin, company: company))
    patch settings_path, params: { settings: { low_stock_percent: "500" } }
    expect(response).to have_http_status(:unprocessable_entity)
  end

  it "blocks managers" do
    sign_in(create(:user, :manager, station: create(:station, company: company)))
    get edit_settings_path
    expect(response).to redirect_to(root_path)
  end
end
