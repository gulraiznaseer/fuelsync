class StaffDuesController < ApplicationController
  load_and_authorize_resource

  def index
    dues = @staff_dues.includes(:user, :station, :shift).recent_first
    dues = dues.where(status: params[:status]) if StaffDue.statuses.key?(params[:status])
    @open_total = @staff_dues.open.sum(:amount)
    @pagy, @staff_dues = pagy(dues)
  end

  def settle
    @staff_due.settle!(status: params[:status], by: current_user)
    redirect_to staff_dues_path, notice: "Marked as #{@staff_due.status}."
  rescue ArgumentError, ActiveRecord::RecordInvalid => e
    redirect_to staff_dues_path, alert: e.message
  end
end
