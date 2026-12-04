# frozen_string_literal: true

module Dlc
  module Locales
    # All two-letter ISO 639-1 language codes. Any of these is accepted as the
    # :locale segment of a url (e.g. /en/..., /es/..., /mr/..., /ta/...).
    ISO_639_1_CODES = %w[
      aa ab ae af ak am an ar as av ay az ba be bg bi bm bn bo br bs ca ce ch co cr cs cu cv cy
      da de dv dz ee el en eo es et eu fa ff fi fj fo fr fy ga gd gl gn gu gv ha he hi ho hr ht
      hu hy hz ia id ie ig ii ik io is it iu ja jv ka kg ki kj kk kl km kn ko kr ks ku kv kw ky
      la lb lg li ln lo lt lu lv mg mh mi mk ml mn mr ms mt my na nb nd ne ng nl nn no nr nv ny
      oc oj om or os pa pi pl ps pt qu rm rn ro ru rw sa sc sd se sg si sk sl sm sn so sq sr ss
      st su sv sw ta te tg th ti tk tl tn to tr ts tt tw ty ug uk ur uz ve vi vo wa wo xh yi yo
      za zh zu
    ].freeze

    # Languages written right-to-left, used to set the dir attribute on <html>.
    RTL_CODES = %w[ar dv fa he ks ku ps sd ug ur yi].freeze

    # Regex for route constraints: matches exactly one ISO 639-1 code.
    ROUTE_CONSTRAINT = /#{Regexp.union(ISO_639_1_CODES).source}/
  end
end

# The locale used when a url has none (e.g. "/"), from default_locale in config/dlc.yml.
default_locale = Rails.application.config.dlc[:default_locale].to_s
unless Dlc::Locales::ISO_639_1_CODES.include?(default_locale)
  raise "default_locale in config/dlc.yml must be an ISO 639-1 code (got #{default_locale.inspect})"
end

Rails.application.config.i18n.available_locales = Dlc::Locales::ISO_639_1_CODES.map(&:to_sym)
Rails.application.config.i18n.default_locale = default_locale.to_sym
# When a UI string or a piece of subsite content has no translation in the
# requested locale, fall back to the default locale instead of showing nothing.
Rails.application.config.i18n.fallbacks = [default_locale.to_sym]
