# frozen_string_literal: true

source 'https://rubygems.org'

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem 'rails', '~> 8.1.4', '>= 8.1.4.1'

# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem 'propshaft'

# Use mysql as the database in deployed environments
gem 'mysql2', '~> 0.5.7'

# Use the Puma web server [https://github.com/puma/puma]
gem 'puma', '>= 5.0'
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem 'importmap-rails'
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem 'jbuilder'

# Compile nokogiri from source: its precompiled x86_64-linux-gnu gem requires glibc >= 2.29,
# but our AlmaLinux 8 servers have glibc 2.28.
gem 'nokogiri', force_ruby_platform: true

# Vite for css and js
gem 'vite_rails'

# Reusable, testable view components
gem 'view_component', '~> 4.25'

# Solr client
gem 'rsolr', '~> 2.6'

# Background jobs, backed by Redis
gem 'resque', '~> 3.0'

# Authentication
gem 'devise', '~> 5.0', '>= 5.0.4'
gem 'omniauth', '~> 2.1'
gem 'omniauth-cul', '~> 0.3'

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: %i[windows jruby]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem 'solid_cable'
gem 'solid_cache'
gem 'solid_queue'

# Reduces boot times through caching; required in config/boot.rb
gem 'bootsnap', require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem 'thruster', require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# gem 'image_processing', '~> 1.2'

group :development, :test do
  # Use sqlite3 as the database in development and test environments.
  gem 'sqlite3', '>= 2.1'

  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem 'debug', platforms: %i[mri windows], require: 'debug/prelude'

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem 'bundler-audit', require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem 'brakeman', require: false

  # Cul code styles
  gem 'rubocul', '~> 4.0'

  # Testing framework
  gem 'rspec-rails', '~> 8.0'
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem 'web-console'

  # Use Capistrano for deployment
  gem 'capistrano', '~> 3.20.1', require: false
  gem 'capistrano-cul', require: false
  gem 'capistrano-passenger', '~> 0.1', require: false
  gem 'capistrano-rails', '~> 1.4', require: false
end
