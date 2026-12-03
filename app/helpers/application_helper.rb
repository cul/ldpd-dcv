# frozen_string_literal: true

module ApplicationHelper
  # Query string parameters carried over when switching language (e.g. the search query).
  LOCALE_SWITCH_PRESERVED_PARAMS = %w[q].freeze

  def html_dir
    Dlc::Locales::RTL_CODES.include?(I18n.locale.to_s) ? 'rtl' : 'ltr'
  end

  # The current url, in another locale.
  def path_for_locale(locale)
    url_for(request.query_parameters.slice(*LOCALE_SWITCH_PRESERVED_PARAMS).merge(locale: locale, only_path: true))
  end

  # Name of a language written in that language (e.g. "Español"), from config/locales/language_names.yml.
  # Falls back to the ISO 639-1 code itself.
  def language_name(locale)
    t("language_names.#{locale}", locale: I18n.default_locale, default: locale.to_s)
  end

  # Locales offered in the language switcher: those the given records have content in, plus the current one.
  def switcher_locales(*records)
    (records.compact.flat_map(&:translated_locales) + [I18n.locale.to_s]).uniq.sort
  end
end
