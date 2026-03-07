require "sidekiq/web"

Rails.application.routes.draw do
  # Sidekiq web UI — protected by basic auth
  Sidekiq::Web.use Rack::Auth::Basic do |username, password|
    ActiveSupport::SecurityUtils.secure_compare(username, ENV.fetch("SIDEKIQ_USERNAME", "admin")) &
    ActiveSupport::SecurityUtils.secure_compare(password, ENV.fetch("SIDEKIQ_PASSWORD", "password"))
  end
  mount Sidekiq::Web => "/sidekiq"

  devise_for :users

  # Health check
  get "health", to: "health#show"
  get "up" => "rails/health#show", as: :rails_health_check

  resources :analyses, only: [:create, :show]
  get "dashboard", to: "dashboard#index"

  root "home#index"
end
