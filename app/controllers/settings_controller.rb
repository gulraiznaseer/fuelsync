# Super admin edits platform defaults; company admin edits their company overrides.
class SettingsController < ApplicationController
  before_action :authorize_settings

  def edit
    @values = scoped_values
  end

  def update
    Setting.save_all(settings_params, company: settings_company)
    redirect_to edit_settings_path, notice: "Settings saved."
  rescue ActiveRecord::RecordInvalid => e
    @values = scoped_values.merge(settings_params.to_h)
    flash.now[:alert] = e.record.errors.full_messages.to_sentence
    render :edit, status: :unprocessable_entity
  end

  private

  def settings_company
    current_user.super_admin? ? nil : current_user.company
  end

  def authorize_settings
    authorize! :manage, Setting.new(company: settings_company)
  end

  def scoped_values
    Setting.where(company: settings_company).pluck(:key, :value).to_h
  end

  def settings_params
    params.fetch(:settings, {}).permit(*Setting::DEFINITIONS.keys)
  end
end
