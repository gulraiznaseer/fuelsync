require "rails_helper"

RSpec.describe "Sessions" do
  let(:user) { create(:user, :manager) }

  it "signs in with valid credentials" do
    sign_in(user)
    expect(response).to redirect_to(root_url)
    follow_redirect!
    expect(response.body).to include(user.name)
  end

  it "rejects a wrong password" do
    sign_in(user, password: "wrongpass")
    expect(response).to redirect_to(new_session_path)
    expect(flash[:alert]).to eq("Wrong email address or password.")
  end

  it "rejects an inactive user" do
    user.update!(active: false)
    sign_in(user)
    expect(flash[:alert]).to include("inactive")
  end

  it "rejects users of an inactive company" do
    user.company.update!(active: false)
    sign_in(user)
    expect(flash[:alert]).to include("inactive")
  end

  it "ends access immediately when a signed-in user is deactivated" do
    sign_in(user)
    user.update!(active: false)
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "signs out" do
    sign_in(user)
    delete session_path
    get root_path
    expect(response).to redirect_to(new_session_path)
  end

  it "redirects guests to sign in" do
    get stations_path
    expect(response).to redirect_to(new_session_path)
  end
end
