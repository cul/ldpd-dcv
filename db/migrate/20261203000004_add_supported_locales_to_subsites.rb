# frozen_string_literal: true

class AddSupportedLocalesToSubsites < ActiveRecord::Migration[8.1]
  def change
    # ISO 639-1 codes of the languages offered in the subsite's language menu, e.g. ["en", "es"].
    # No database default: MySQL doesn't allow defaults on JSON columns. The default is set in the
    # Subsite model, so add the column as nullable, backfill it, then disallow nulls.
    add_column :subsites, :supported_locales, :json

    # Existing subsites start out supporting only the default locale
    reversible do |direction|
      direction.up do
        execute "UPDATE subsites SET supported_locales = #{quote([I18n.default_locale.to_s].to_json)}"
      end
    end

    change_column_null :subsites, :supported_locales, false
  end
end
