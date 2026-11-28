class ExpenseCategoriesController < ApplicationController
  load_and_authorize_resource

  def index
    @pagy, @expense_categories = pagy(@expense_categories.ordered)
  end

  def new; end

  def create
    if @expense_category.save
      redirect_to expense_categories_path, notice: "Category added."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @expense_category.update(expense_category_params)
      redirect_to expense_categories_path, notice: "Category updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private

  def expense_category_params
    params.require(:expense_category).permit(:name, :active)
  end
end
