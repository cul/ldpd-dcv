# frozen_string_literal: true

Rails.application.routes.draw do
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
    get '/', to: 'subsites#index', as: :home

    scope ':subsite_key', constraints: { subsite_key: Subsite::KEY_PATTERN } do
      get '/', to: 'subsites#show', as: :subsite
      # Shared by every subsite; 'search' is therefore a reserved page slug (see SubsitePage::RESERVED_SLUGS)
      get 'search', to: 'subsites#search', as: :subsite_search
      get ':slug', to: 'subsites#page', as: :subsite_page, constraints: { slug: Subsite::KEY_PATTERN }
    end
  end

  # "/" has no locale, so send visitors to the home page in the default locale
  root to: redirect("/#{I18n.default_locale}")
end
