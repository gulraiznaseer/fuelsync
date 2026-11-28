require "rails_helper"

RSpec.describe "Authentication" do
  let(:user) { create(:user, :manager, name: "Bilal Manager") }

  it "signs in and out" do
    sign_in(user)
    expect(page).to have_content("Dashboard")
    expect(page).to have_content("Bilal Manager")

    click_button "Sign out"
    expect(page).to have_button("Sign in")
  end

  it "shows an error for wrong credentials" do
    sign_in(user, password: "nope12345")
    expect(page).to have_content("Wrong email address or password.")
  end
end
