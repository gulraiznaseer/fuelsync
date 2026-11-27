class SessionsController < ApplicationController
  allow_unauthenticated_access only: %i[ new create ]
  skip_authorization_check
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_session_path, alert: "Try again later." }

  layout "auth"

  def new
    redirect_to root_path if authenticated?
  end

  def create
    user = User.authenticate_by(params.permit(:email_address, :password))

    if user&.can_sign_in?
      start_new_session_for user
      redirect_to after_authentication_url
    elsif user
      redirect_to new_session_path, alert: "Your account is inactive. Contact your administrator."
    else
      redirect_to new_session_path, alert: "Wrong email address or password."
    end
  end

  def destroy
    terminate_session
    redirect_to new_session_path, status: :see_other
  end
end
