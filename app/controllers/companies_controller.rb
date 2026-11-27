class CompaniesController < ApplicationController
  load_and_authorize_resource

  def index
    @pagy, @companies = pagy(@companies.ordered)
  end

  def show
    ActsAsTenant.with_tenant(@company) do
      @stations = @company.stations.ordered.to_a
    end
    @admins = @company.users.admin.ordered
  end

  def new; end

  def create
    if @company.save
      redirect_to @company, notice: "Company created. Now add its admin."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @company.update(company_params)
      redirect_to @company, notice: "Company updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  # Super admin: browse this company's data read-only.
  def view
    authorize! :read, @company
    session[:viewing_company_id] = @company.id
    redirect_to root_path, notice: "Viewing #{@company.name} (read-only)."
  end

  def stop_viewing
    authorize! :index, Company
    session.delete(:viewing_company_id)
    redirect_to companies_path, status: :see_other
  end

  private

  def company_params
    params.require(:company).permit(:name, :phone, :address, :max_stations, :active)
  end
end
