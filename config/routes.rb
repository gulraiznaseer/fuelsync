Rails.application.routes.draw do
  resource :session, only: %i[new create destroy]

  resources :companies, except: :destroy do
    post :view, on: :member
    delete :stop_viewing, on: :collection
  end
  resources :stations, except: :destroy
  resources :users, except: :destroy
  resource :settings, only: %i[edit update]

  get "up" => "rails/health#show", as: :rails_health_check

  root "dashboard#show"
end
