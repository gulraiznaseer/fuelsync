module RequestAuthHelpers
  def sign_in(user, password: "password123")
    post session_path, params: { email_address: user.email_address, password: password }
  end
end

module SystemAuthHelpers
  def sign_in(user, password: "password123")
    visit new_session_path
    fill_in "Email", with: user.email_address
    fill_in "Password", with: password
    click_button "Sign in"
    expect(page).to have_button("Sign out") if password == "password123"
  end
end

RSpec.configure do |config|
  config.include RequestAuthHelpers, type: :request
  config.include SystemAuthHelpers, type: :system
end
