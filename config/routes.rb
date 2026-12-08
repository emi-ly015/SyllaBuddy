Rails.application.routes.draw do
  # Devise routes must come before `resources :users`, otherwise
  # /users/sign_in is matched as /users/:id and sent to users#show.
  devise_for :users, only: [ :sessions, :omniauth_callbacks ],
      controllers: {
        registrations: "registrations",
        omniauth_callbacks: "omniauth_callbacks"
      }

  get "feed", to: "posts#index", as: :feed
  resources :posts do
    resources :comments
  end

  resources :chat_messages do
    member do
      post :regenerate
    end
  end

  resources :syllabi do
    resources :chat_messages, only: %i[index create]
    member do
      post :retry, action: :retry_extraction
    end
  end

  resources :events do
    resource :calendar_sync, only: :create
  end

  resource :google_calendar_connection,
    only: [ :new, :create, :show ],
    controller: "google_calendar_connections"
  get "google_calendar/callback", to: "google_calendar_connections#callback", as: :google_calendar_callback
  post "google_calendar/webhook", to: "google_calendar_webhooks#create", as: :google_calendar_webhook
  resources :meeting_invitations, only: %i[index new create update]
  resources :friends
  resources :courses
  resources :peer_connections, only: :index

  resource :assistant, only: :show do
    resources :recommendations, only: :create
    resources :saved_projects, only: :create
    resource :mind_map, only: %i[show create]
    resources :cold_emails, only: %i[new create]
  end

  resources :users do
    resource :timetable, only: :show
  end

  get "notifications/settings",
    to: "notifications#settings",
    as: "notifications_settings"

  patch "notifications/settings",
    to: "notifications#update"

  resources :private_messages, only: [ :show ]

  devise_scope :user do
    get "register", to: "registrations#new", as: :new_user_registration
    post "register", to: "registrations#create", as: :user_registration
  end
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "home#index"
end
