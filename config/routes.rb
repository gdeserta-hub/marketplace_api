Rails.application.routes.draw do
  mount Rswag::Ui::Engine => "/api-docs"
  mount Rswag::Api::Engine => "/api-docs"
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      resources :api_developers, only: %i[index show]
      resources :api_sessions, only: %i[index show create destroy] do
        delete :logout, on: :collection
      end
    end
  end
end
