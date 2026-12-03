# frozen_string_literal: true

# Stores translated attribute values in a JSON column named "#{attribute}_translations",
# keyed by locale, e.g. { "en" => "Maps", "es" => "Mapas" }.
#
#   class Subsite < ApplicationRecord
#     include Translatable
#     translates :title
#   end
#
#   subsite.title                  # value for I18n.locale, falling back through I18n.fallbacks
#   subsite.title(:es)             # value for a specific locale (with fallbacks)
#   subsite.title = 'Maps'         # writes the value for I18n.locale
#   subsite.title_translations     # the full hash
module Translatable
  extend ActiveSupport::Concern

  class_methods do
    def translated_attributes
      @translated_attributes ||= []
    end

    def translates(*attributes)
      attributes.each do |attribute|
        translated_attributes << attribute

        define_method(attribute) { |locale = I18n.locale| read_translation(attribute, locale) }
        define_method(:"#{attribute}=") { |value| write_translation(attribute, I18n.locale, value) }
      end
    end
  end

  def read_translation(attribute, locale)
    translations = public_send(:"#{attribute}_translations") || {}
    translation_lookup_order(locale).each do |candidate|
      value = translations[candidate.to_s]
      return value if value.present?
    end
    nil
  end

  def write_translation(attribute, locale, value)
    translations = (public_send(:"#{attribute}_translations") || {}).dup
    translations[locale.to_s] = value
    public_send(:"#{attribute}_translations=", translations)
  end

  # Locales that have a value for at least one translated attribute.
  def translated_locales
    self.class.translated_attributes.flat_map { |attribute|
      (public_send(:"#{attribute}_translations") || {}).select { |_locale, value| value.present? }.keys
    }.uniq.sort
  end

  private

  def translation_lookup_order(locale)
    chain = I18n.respond_to?(:fallbacks) ? I18n.fallbacks[locale] : [locale]
    (chain + [I18n.default_locale]).map(&:to_s).uniq
  end
end
