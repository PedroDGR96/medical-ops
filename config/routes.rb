Rails.application.routes.draw do
  devise_for :users, controllers: { sessions: "users/sessions" }

  resources :users, only: %i[index new create edit update]
  resource :password_change, only: %i[edit update], controller: "password_changes"
  resource :settings, only: %i[edit update]

  root to: "home#index"

  # Clinic vertical routes land here as models/controllers are scaffolded.

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
end
