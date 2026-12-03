# frozen_string_literal: true

class CreateSubsites < ActiveRecord::Migration[8.1]
  def change
    create_table :subsites do |t|
      t.string :key, null: false
      t.json :title_translations, null: false, default: {}
      t.json :description_translations, null: false, default: {}
      # Filters applied to every search performed within this subsite, e.g.
      # { "collection" => ["Maps"], "format" => ["image"] }
      t.json :search_filters, null: false, default: {}
      t.timestamps
    end
    add_index :subsites, :key, unique: true
  end
end
