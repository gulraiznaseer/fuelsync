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

  get "up" => "rails/health#show", as: :rails_health_check

  root "dashboard#show"
end
