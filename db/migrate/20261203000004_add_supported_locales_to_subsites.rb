# frozen_string_literal: true

class AddSupportedLocalesToSubsites < ActiveRecord::Migration[8.1]
  def change
    # ISO 639-1 codes of the languages offered in the subsite's language menu, e.g. ["en", "es"]
    add_column :subsites, :supported_locales, :json, null: false, default: []

    # Existing subsites start out supporting only the default locale
    reversible do |direction|
      direction.up do
        execute "UPDATE subsites SET supported_locales = #{quote([I18n.default_locale.to_s].to_json)}"
      end
    end
  end
end
