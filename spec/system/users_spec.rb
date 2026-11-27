require "rails_helper"

RSpec.describe "Managing users" do
  let(:company) { create(:company) }
  let!(:station) { create(:station, company: company, name: "Ravi Road") }
  let(:admin) { create(:user, :admin, company: company) }

  it "admin creates a manager after reviewing the details", :js do
    sign_in(admin)
    click_link "Users"
    click_link "New user"

    fill_in "Name", with: "Sara Khan"
    fill_in "Email", with: "sara@example.com"
    fill_in "Password", with: "password123"
    select "Manager", from: "Role"
    select "Ravi Road", from: "Station"
    click_button "Save"

    within "[data-testid=review-modal]" do
      expect(page).to have_content("Sara Khan")
      expect(page).to have_content("Ravi Road")
      expect(page).to have_content("••••••••")
      click_button "Confirm & save"
    end

    expect(page).to have_content("User created.")
    expect(User.find_by(email_address: "sara@example.com")).to have_attributes(role: "manager", station: station)
  end

  it "going back from the review modal does not save", :js do
    sign_in(admin)
    visit new_user_path
    fill_in "Name", with: "Not Saved"
    fill_in "Email", with: "nosave@example.com"
    fill_in "Password", with: "password123"
    click_button "Save"
    within("[data-testid=review-modal]") { click_button "Go back" }

    expect(page).to have_current_path(new_user_path)
    expect(User.find_by(email_address: "nosave@example.com")).to be_nil
  end
end
