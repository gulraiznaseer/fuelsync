class FuelTypesController < ApplicationController
  load_and_authorize_resource

  def index
    @pagy, @fuel_types = pagy(@fuel_types.ordered)
  end

  def new; end

  def create
    if @fuel_type.save
      redirect_to fuel_types_path, notice: "Fuel type created."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @fuel_type.update(fuel_type_params)
      redirect_to fuel_types_path, notice: "Fuel type updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def fuel_type_params
    params.require(:fuel_type).permit(:name, :unit, :active)
  end
end
