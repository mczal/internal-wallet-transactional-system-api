Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  resource :session, only: %i[create destroy]
  resource :wallet, only: :show do
    scope module: :wallets do
      resources :transactions, only: :index
      resources :deposits, :withdrawals, :transfers, only: :create
    end
  end
  resources :wallets, only: :index
end
