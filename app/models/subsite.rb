# frozen_string_literal: true

class Subsite < ApplicationRecord
  include Translatable

  # Used for subsite keys and page slugs. KEY_PATTERN is unanchored for use in route constraints.
  KEY_PATTERN = /[a-z0-9]+(?:[-_][a-z0-9]+)*/
  KEY_FORMAT = /\A#{KEY_PATTERN.source}\z/

  translates :title, :description

  has_many :pages, -> { order(:slug) }, class_name: 'SubsitePage', dependent: :destroy, inverse_of: :subsite
  # Optional page rendered at /:locale/:subsite_key in place of the default subsite home page.
  belongs_to :home_page, class_name: 'SubsitePage', optional: true

  validates :key, presence: true, uniqueness: true, format: { with: KEY_FORMAT }
  validate :default_locale_title_present
  validate :search_filters_shape
  validate :home_page_belongs_to_subsite

  def to_param
    key
  end

  # Pages to list in the subsite navigation; the home page is reached through the subsite's Home link.
  def navigation_pages
    pages.reject { |page| page.id == home_page_id }
  end

  private

  def home_page_belongs_to_subsite
    return if home_page.nil? || (persisted? && home_page.subsite_id == id)

    errors.add(:home_page, 'must be one of this subsite\'s pages')
  end

  def default_locale_title_present
    return if title_translations&.dig(I18n.default_locale.to_s).present?

    errors.add(:title, "must have a #{I18n.default_locale} translation")
  end

  # search_filters must be a hash of field name => array of string values.
  def search_filters_shape
    valid = search_filters.is_a?(Hash) && search_filters.all? do |field, values|
      field.is_a?(String) && values.is_a?(Array) && values.all?(String)
    end
    errors.add(:search_filters, 'must map field names to arrays of strings') unless valid
  end
end
