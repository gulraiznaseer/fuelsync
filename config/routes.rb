Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]

  resources :companies, except: :destroy do
    post :view, on: :member
    delete :stop_viewing, on: :collection
  end
  resources :stations, except: :destroy
  resources :users, except: :destroy
  resource :settings, only: %i[edit update]

  resources :fuel_types, except: %i[show destroy]
  resources :suppliers, except: :destroy do
    resources :supplier_payments, only: %i[new create], path: "payments"
  end
  resources :supplier_payments, only: %i[edit update destroy], path: "supplier-payments"
  resources :tanks, except: :destroy
  resources :fuel_purchases, path: "purchases"
  resources :tank_readings, path: "dips", except: :show

  resources :fuel_prices, path: "prices", except: :show
  resources :nozzles, except: %i[show destroy]
  resources :card_machines, path: "card-machines", except: %i[show destroy]
  resources :customers, except: :destroy do
    resources :payments, only: %i[new create]
  end
  resources :payments, only: %i[edit update destroy]
  resources :shifts, only: %i[index show new create] do
    member do
      get :close, action: :close_form, as: :close_form
      post :close
    end
    resources :sales, only: :create
  end
  resources :sales, only: %i[edit update destroy]
  resources :staff_dues, path: "staff-dues", only: :index do
    patch :settle, on: :member
  end

  resources :expense_categories, path: "expense-categories", except: %i[show destroy]
  resources :expenses, except: :show
  resources :month_closings, path: "month-closing", only: %i[index create destroy]

  resources :reports, only: :index do
    collection do
      get :profit
      get :expenses
      get :daily_sales, path: "daily-sales"
      get :stock_movement, path: "stock-movement"
      get :credit_balances, path: "credit-balances"
      get :supplier_balances, path: "supplier-balances"
    end
  end

  get "up" => "rails/health#show", as: :rails_health_check

  root "dashboard#show"
end
