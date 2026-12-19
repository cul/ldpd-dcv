# frozen_string_literal: true

namespace :dlc do
  namespace :setup do
    desc 'Set up sample subsites'
    task sample_subsites: :environment do
      # Collections subsite, viewable at /en/collections
      collections_subsite = Subsite.find_or_initialize_by(key: 'collections')
      collections_subsite.update!(
        title_translations: { 'en' => 'Digital Library Collections', 'es' => 'Colecciones' },
        description_translations: {
          'en' => 'Our digital libray collections.',
          'es' => 'Nuestras colecciones de biblioteca digital.'
        },
        search_filters: {},
        supported_locales: %w[en es]
      )

      collections_about_page = collections_subsite.pages.find_or_initialize_by(slug: 'about')
      collections_about_page.update!(
        title_translations: { 'en' => 'About', 'es' => 'Acerca de' },
        body_translations: {
          'en' => '<p>About our collections.</p>',
          'es' => '<p>Sobre nuestras colecciones.</p>'
        }
      )

      collections_subsite.update!(home_page: nil)

      # Example subsite, viewable at /en/example, /es/example, /en/example/search and /en/example/about
      example_subsite = Subsite.find_or_initialize_by(key: 'example')
      example_subsite.update!(
        title_translations: { 'en' => 'Example Collection', 'es' => 'Colección de ejemplo' },
        description_translations: {
          'en' => 'An example subsite.',
          'es' => 'Un subsitio de ejemplo.'
        },
        search_filters: { 'collection' => ['Example Collection'] },
        supported_locales: %w[en es]
      )

      example_about_page = example_subsite.pages.find_or_initialize_by(slug: 'about')
      example_about_page.update!(
        title_translations: { 'en' => 'About', 'es' => 'Acerca de' },
        body_translations: {
          'en' => '<p>About this collection.</p>',
          'es' => '<p>Acerca de esta colección.</p>'
        }
      )

      # Rendered at /en/example in place of the search page
      example_home_page = example_subsite.pages.find_or_initialize_by(slug: 'welcome')
      example_home_page.update!(
        layout: :subsite_home,
        title_translations: { 'en' => 'Welcome', 'es' => 'Bienvenidos' },
        body_translations: {
          'en' => '<p>Welcome to the Example Collection.</p>',
          'es' => '<p>Bienvenidos a la Colección de ejemplo.</p>'
        }
      )
      example_subsite.update!(home_page: example_home_page)

      # Restricted subsite, viewable at /en/restricted, /es/restricted, /en/restricted/search and /en/restricted/about
      # Only accessible by testuser and devuser (not otheruser)
      restricted_subsite = Subsite.find_or_initialize_by(key: 'restricted')
      restricted_subsite.update!(
        access_restrictions: { 'uids' => %w[testuser devuser] },
        title_translations: { 'en' => 'Example Restricted Collection', 'es' => 'Colección restringida de ejemplo' },
        description_translations: {
          'en' => 'An example restricted subsite.',
          'es' => 'Un subsitio restringido de ejemplo.'
        },
        search_filters: { 'collection' => ['Example Collection'] },
        supported_locales: %w[en es]
      )

      restricted_about_page = restricted_subsite.pages.find_or_initialize_by(slug: 'about')
      restricted_about_page.update!(
        title_translations: { 'en' => 'About', 'es' => 'Acerca de' },
        body_translations: {
          'en' => '<p>About this collection.</p>',
          'es' => '<p>Acerca de esta colección.</p>'
        }
      )

      # Rendered at /en/restricted in place of the search page
      restricted_home_page = restricted_subsite.pages.find_or_initialize_by(slug: 'welcome')
      restricted_home_page.update!(
        layout: :subsite_home,
        title_translations: { 'en' => 'Welcome', 'es' => 'Bienvenidos' },
        body_translations: {
          'en' => '<p>Welcome to the Example Restricted Collection.</p>',
          'es' => '<p>Bienvenidos a la Colección de ejemplo.</p>'
        }
      )
      restricted_subsite.update!(home_page: restricted_home_page)

      puts 'Sample subsites set up: collections, example, restricted'
    end

    desc 'Set up sample users for local development'
    task sample_users: :environment do
      abort 'Sample users are for development only.' unless Rails.env.development?

      [
        { uid: 'testuser', email: 'testuser@example.com' },
        { uid: 'otheruser', email: 'otheruser@example.com' },
        { uid: 'devuser', email: 'devuser@example.com' }
      ].each do |attrs|
        user = User.find_or_initialize_by(uid: attrs[:uid])
        user.update!(email: attrs[:email], password: 'password123')
      end

      # An admin user, who can use /admin and /resque
      admin_user = User.find_or_initialize_by(uid: 'adminuser')
      admin_user.update!(email: 'adminuser@example.com', password: 'password123', is_admin: true)

      puts 'Sample users set up: testuser, otheruser, devuser, adminuser (password: password123; adminuser is an admin)'
    end
  end
end
