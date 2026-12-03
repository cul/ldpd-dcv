# frozen_string_literal: true

class SubsitePage < ApplicationRecord
  include Translatable

  # Slugs that would collide with routes shared by every subsite.
  RESERVED_SLUGS = %w[search].freeze

  translates :title, :body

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

  private

  def default_locale_title_present
    return if title_translations&.dig(I18n.default_locale.to_s).present?

    errors.add(:title, "must have a #{I18n.default_locale} translation")
  end
end
