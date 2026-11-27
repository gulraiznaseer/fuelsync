class ApplicationController < ActionController::Base
  include Authentication
  include Pagy::Backend

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  set_current_tenant_through_filter
  before_action :set_tenant
  around_action :use_company_time_zone
  check_authorization unless: :skip_authorization_check?

  helper_method :current_user, :viewing_company

  rescue_from CanCan::AccessDenied do |exception|
    respond_to do |format|
      format.html { redirect_to root_path, alert: exception.message, status: :see_other }
      format.any { head :forbidden }
    end
  end

  private

  def current_user
    Current.user
  end

  def current_ability
    @current_ability ||= Ability.new(current_user)
  end

  # Company users always work inside their own company.
  # Super admins work across companies, or "view" one company read-only.
  def set_tenant
    return unless current_user

    company = current_user.super_admin? ? viewing_company : current_user.company
    set_current_tenant(company)
    Current.company = company
  end

  def viewing_company
    return unless current_user&.super_admin? && session[:viewing_company_id]

    @viewing_company ||= Company.find_by(id: session[:viewing_company_id])
  end

  def use_company_time_zone(&block)
    Time.use_zone(Setting.get(:time_zone, company: Current.company), &block)
  end

  def skip_authorization_check?
    false
  end
end
