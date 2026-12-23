# frozen_string_literal: true

module MyModule
  # Proof of concept: a subsite shown as a card. Its text comes from three places:
  #   - this component's sidecar files (subsite_component.en.yml, .es.yml, ...), read with t('.key')
  #   - config/locales, shared by the whole app, read with the full key, e.g. t('subsites.nav.search')
  #   - the subsite itself (title and description), translated by the Translatable concern
  class SubsiteComponent < ViewComponent::Base
    def initialize(subsite:)
      super()
      @subsite = subsite
    end

    private

    # Each language's name written in that language, from config/locales/language_names.yml
    def language_names
      @subsite.supported_locales.map { |locale| helpers.language_name(locale) }
    end
  end
end
