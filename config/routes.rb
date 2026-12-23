# frozen_string_literal: true

require 'resque/server'

Rails.application.routes.draw do
  devise_for :users, controllers: { omniauth_callbacks: 'users/omniauth_callbacks' }
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get 'up' => 'rails/health#show', as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Every public page lives under a two-letter ISO 639-1 locale, e.g. /en/maps or /es/maps/search
  scope ':locale', constraints: { locale: Dlc::Locales::ROUTE_CONSTRAINT } do
    # Home page: links to every subsite
    get '/', to: 'pages#home', as: :home
    # Proof of concept page for ViewComponent translation sidecar files(Demo only).
    get 'poc', to: 'poc#show', as: :poc

    scope ':subsite_key', constraints: { subsite_key: Subsite::KEY_PATTERN } do
      get '/', to: 'subsites#show', as: :subsite
      # Shared by every subsite; 'search' is therefore a reserved page slug (see SubsitePage::RESERVED_SLUGS)
      get 'search', to: 'subsites#search', as: :subsite_search
      get ':slug', to: 'subsites#page', as: :subsite_page, constraints: { slug: Subsite::KEY_PATTERN }
    end
  end

  # Admin section. Declared before the locale-less redirect below, which would otherwise catch /admin/subsites.
  namespace :admin do
    get '/', to: redirect('/admin/subsites')
    resources :subsites, param: :subsite_key, constraints: { subsite_key: Subsite::KEY_PATTERN } do
      # Page where the user types the subsite key to confirm deleting it
      get :confirm_delete, on: :member
    end
  end

  # Publish API
  namespace :api, defaults: { format: :json } do
    namespace :v1 do
      put 'publish/:id', to: 'publish#update'
      delete 'publish/:id', to: 'publish#destroy'
    end
  end

  # Resque web interface, for admin users only. Logged out visitors are sent to the login page,
  # and logged in users who are not admins get a 404.
  # This must come after `devise_for :users` (the first line of this file), which sets up the login session.
  authenticate :user, ->(user) { user.is_admin? } do
    mount Resque::Server.new, at: '/resque'
  end

  # The home page, rendered in the default locale (default_locale in config/dlc.yml) since the url has none
  root to: 'pages#home'

  # Other urls without a locale redirect to the same page in the default locale:
  # "/example" -> "/en/example", "/example/search?q=x" -> "/en/example/search?q=x"
  # A temporary redirect, since the default locale is configurable
  to_default_locale = redirect(status: 302) do |_params, request|
    "/#{I18n.default_locale}#{request.fullpath.delete_suffix('/')}"
  end
  # Only when the first segment isn't a locale, so that unknown pages like /en/nope still 404 instead of redirecting
  constraints(->(request) { Dlc::Locales::ISO_639_1_CODES.exclude?(request.path.split('/')[1]) }) do
    get ':subsite_key(/:slug)', to: to_default_locale,
                                constraints: { subsite_key: Subsite::KEY_PATTERN, slug: Subsite::KEY_PATTERN }
  end
end
