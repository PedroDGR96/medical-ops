Rails.application.routes.draw do
  devise_for :users, controllers: { sessions: "users/sessions" }

  resources :users, only: %i[index new create edit update]
  resource :password_change, only: %i[edit update], controller: "password_changes"
  resource :settings, only: %i[edit update]
  resource :integrations, only: %i[edit update]
  post "integrations/test/:provider", to: "integrations#test_connection", as: :integrations_test_connection

  root to: "home#index"

  resources :patients do
    resources :encounters, only: %i[index show new create edit update]
  end
  resources :appointments, only: %i[index new create edit update]

  # LGPD Compliance
  get "privacy", to: "privacy#show", as: :privacy_policy
  resource :compliance, only: :show, controller: "compliance_dashboard"
  resources :data_subject_requests, only: %i[index new show create update]

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
end
