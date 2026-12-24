# frozen_string_literal: true

class Subsite < ApplicationRecord # rubocop:disable Metrics/ClassLength
  include Translatable

  # Used for subsite keys and page slugs. KEY_PATTERN is unanchored for use in route constraints.
  KEY_PATTERN = /[a-z0-9]+(?:[-_][a-z0-9]+)*/
  KEY_FORMAT = /\A#{KEY_PATTERN.source}\z/

  # Keys that would collide with routes:
  #   new - the /admin/subsites/new route
  #   the others - top-level routes (/admin, /api, /rails, /resque, /up, /users), which are matched before /:subsite_key
  RESERVED_KEYS = %w[admin api new rails resque up users].freeze

  translates :title, :description

  # Defaults for JSON columns are set here, since MySQL doesn't allow database defaults on JSON columns.
  attribute :title_translations, default: -> { {} }
  attribute :description_translations, default: -> { {} }
  attribute :search_filters, default: -> { {} }
  attribute :access_restrictions, default: -> { {} }

  # ISO 639-1 codes of the languages offered in this subsite's language menu. Always includes the
  # default locale, since that's the language untranslated content falls back to.
  attribute :supported_locales, default: -> { [I18n.default_locale.to_s] }

  has_many :pages, -> { order(:slug) }, class_name: 'SubsitePage', dependent: :destroy, inverse_of: :subsite
  # Optional page rendered at /:locale/:subsite_key. Without one, the subsite's search page is rendered there.
  belongs_to :home_page, class_name: 'SubsitePage', optional: true

  validates :key, presence: true, uniqueness: true, format: { with: KEY_FORMAT }, exclusion: { in: RESERVED_KEYS }
  validate :default_locale_title_present
  validate :search_filters_shape
  validate :home_page_belongs_to_subsite
  validate :supported_locales_valid
  validate :access_restrictions_shape
  before_validation :remove_empty_uids

  # Languages offered by any subsite, plus the default locale.
  def self.all_supported_locales
    (pluck(:supported_locales).flatten + [I18n.default_locale.to_s]).uniq.sort
  end

  def to_param
    key
  end

  # Pages to list in the subsite navigation; the home page is reached through the subsite's Home link.
  def navigation_pages
    pages.reject { |page| page.id == home_page_id }
  end

  # Stored as JSON, so keys are strings once saved. Accept symbol keys too, e.g. { uids: ['abc123'] }.
  def access_restrictions=(value)
    super(value.is_a?(Hash) ? value.deep_stringify_keys : value)
  end

  def restricted_uids
    Array(access_restrictions&.dig('uids'))
  end

  def access_restricted?
    restricted_uids.any?
  end

  # Anyone can view an unrestricted subsite; a restricted one only by a user whose uid is listed.
  def accessible_by?(user)
    !access_restricted? || restricted_uids.include?(user&.uid)
  end

  # Locales to show translation fields for when editing: the default locale first, then the
  # supported locales, then any other locale that already has a translation.
  def editable_locales
    ([I18n.default_locale.to_s] + Array(supported_locales) +
      title_translations.keys + description_translations.keys).uniq
  end

  # supported_locales as text for a form field, e.g. "en es mr". Accepts codes separated by spaces or commas.
  def supported_locales_text
    Array(supported_locales).join(' ')
  end

  def supported_locales_text=(text)
    self.supported_locales = text.to_s.downcase.split(/[\s,]+/).compact_blank.uniq
  end

  # restricted_uids as text for a form field, one uid per line.
  def restricted_uids_text
    restricted_uids.join("\n")
  end

  # Accepts uids separated by whitespace or commas.
  # Blank text removes the restriction, making a subsite public.
  def restricted_uids_text=(text)
    self.access_restrictions = { 'uids' => text.to_s.split(/[\s,]+/).compact_blank.uniq }
  end

  # search_filters as JSON text for a form field. Invalid JSON is kept as typed and reported as a validation error.
  def search_filters_json
    @search_filters_json || JSON.pretty_generate(search_filters || {})
  end

  def search_filters_json=(json)
    @search_filters_json = json
    @search_filters_json_invalid = false
    self.search_filters = json.blank? ? {} : JSON.parse(json)
  rescue JSON::ParserError
    @search_filters_json_invalid = true
  end

  private

  def supported_locales_valid
    unless supported_locales.is_a?(Array) && (supported_locales - Dlc::Locales::ISO_639_1_CODES).empty?
      return errors.add(:supported_locales, 'must be a list of ISO 639-1 codes')
    end

    return if supported_locales.include?(I18n.default_locale.to_s)

    errors.add(:supported_locales, "must include the default locale (#{I18n.default_locale})")
  end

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
    return errors.add(:search_filters, 'is not valid JSON') if @search_filters_json_invalid

    valid = search_filters.is_a?(Hash) && search_filters.all? do |field, values|
      field.is_a?(String) && values.is_a?(Array) && values.all?(String)
    end
    errors.add(:search_filters, 'must map field names to arrays of strings') unless valid
  end

  # access_restrictions must be {} or { "uids" => [uid strings] }. Only "uids" is supported for now.
  def access_restrictions_shape
    uids = access_restrictions.is_a?(Hash) ? access_restrictions['uids'] : nil
    valid = access_restrictions.is_a?(Hash) &&
            (access_restrictions.keys - ['uids']).empty? &&
            (uids.nil? || (uids.is_a?(Array) && uids.all?(String)))
    errors.add(:access_restrictions, 'must be empty or have a "uids" list of strings') unless valid
  end

  # An empty uids list means the subsite is public, so drop the key: { "uids" => [] } becomes {}.
  def remove_empty_uids
    return unless access_restrictions.is_a?(Hash) && access_restrictions.key?('uids')
    return if access_restrictions['uids'].present?

    self.access_restrictions = access_restrictions.except('uids')
  end
end
