# frozen_string_literal: true

class SubsitePage < ApplicationRecord
  include Translatable

  # Slugs that would collide with routes:
  # search - the /:locale/:subsite_key/search route shared by every subsite
  # new    - the /admin/subsites/:subsite_key/pages/new route
  RESERVED_SLUGS = %w[search new].freeze

  translates :title, :body

  # Defaults for JSON columns are set here, since MySQL doesn't allow database defaults on JSON columns.
  attribute :title_translations, default: -> { {} }
  attribute :body_translations, default: -> { {} }

  # The page renders with app/views/subsites/layouts/#{layout}:
  #   standard     - a simple full-width page
  #   subsite_home - a wide image header and a small right-hand sidebar
  # Methods are prefixed (layout_standard?, SubsitePage.layout_subsite_home) to keep the names unambiguous.
  enum :layout, { standard: 'standard', subsite_home: 'subsite_home' }, default: :standard, prefix: true, validate: true

  belongs_to :subsite, inverse_of: :pages

  validates :slug, presence: true,
                   uniqueness: { scope: :subsite_id },
                   format: { with: Subsite::KEY_FORMAT },
                   exclusion: { in: RESERVED_SLUGS }
  validate :default_locale_title_present

  def to_param
    slug
  end

  def home_page?
    subsite.home_page_id == id
  end

  # Locales to show translation fields for when editing: the default locale first, then the
  # subsite's supported locales, then any other locale that already has a translation.
  def editable_locales
    ([I18n.default_locale.to_s] + Array(subsite.supported_locales) +
      title_translations.keys + body_translations.keys).uniq
  end

  private

  def default_locale_title_present
    return if title_translations&.dig(I18n.default_locale.to_s).present?

    errors.add(:title, "must have a #{I18n.default_locale} translation")
  end
end
