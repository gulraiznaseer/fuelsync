require "rails_helper"

RSpec.describe "db/seeds.rb" do
  it "builds consistent demo data and is safe to run twice" do
    expect { load Rails.root.join("db/seeds.rb") }.to output(/Demo logins/).to_stdout
    company = Company.find_by!(name: "Demo Fuels")

    ActsAsTenant.with_tenant(company) do
      Tank.find_each { |tank| expect(tank.current_stock_litres).to eq(tank.stock_movements.sum(:quantity_litres)) }
      expect(Shift.open.count).to eq(1)
      expect(Shift.closed.count).to eq(12)
    end
    expect(User.pluck(:email_address)).to include("super@fuelsync.test", "admin@fuelsync.test", "manager@fuelsync.test", "attendant@fuelsync.test")

    expect { load Rails.root.join("db/seeds.rb") }.to output(/skipping/).to_stdout
  end
end
