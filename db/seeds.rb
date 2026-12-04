# frozen_string_literal: true

# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

def create_main_collections_subsite
  # Collections subsite, viewable at /en/example
  subsite = Subsite.find_or_initialize_by(key: 'collections')
  subsite.update!(
    title_translations: { 'en' => 'Digital Library Collections', 'es' => 'Colecciones' },
    description_translations: {
      'en' => 'Our digital libray collections.',
      'es' => 'Nuestras colecciones de biblioteca digital.'
    },
    search_filters: { },
    supported_locales: %w[en es]
  )

  page = subsite.pages.find_or_initialize_by(slug: 'about')
  page.update!(
    title_translations: { 'en' => 'About', 'es' => 'Acerca de' },
    body_translations: {
      'en' => '<p>About our collections.</p>',
      'es' => '<p>Sobre nuestras colecciones.</p>'
    }
  )

  subsite.update!(home_page: nil)
end

def create_sample_subsite
  # Example subsite, viewable at /en/example, /es/example, /en/example/search and /en/example/about
  subsite = Subsite.find_or_initialize_by(key: 'example')
  subsite.update!(
    title_translations: { 'en' => 'Example Collection', 'es' => 'Colección de ejemplo' },
    description_translations: {
      'en' => 'An example subsite.',
      'es' => 'Un subsitio de ejemplo.'
    },
    search_filters: { 'collection' => ['Example Collection'] },
    supported_locales: %w[en es]
  )

  page = subsite.pages.find_or_initialize_by(slug: 'about')
  page.update!(
    title_translations: { 'en' => 'About', 'es' => 'Acerca de' },
    body_translations: {
      'en' => '<p>About this collection.</p>',
      'es' => '<p>Acerca de esta colección.</p>'
    }
  )

  # Rendered at /en/example in place of the search page
  home_page = subsite.pages.find_or_initialize_by(slug: 'welcome')
  home_page.update!(
    layout: :subsite_home,
    title_translations: { 'en' => 'Welcome', 'es' => 'Bienvenidos' },
    body_translations: {
      'en' => '<p>Welcome to the Example Collection.</p>',
      'es' => '<p>Bienvenidos a la Colección de ejemplo.</p>'
    }
  )
  subsite.update!(home_page: home_page)
end

if Rails.env.development?
  create_main_collections_subsite
  create_sample_subsite
end
