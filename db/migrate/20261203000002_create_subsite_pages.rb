# frozen_string_literal: true

class CreateSubsitePages < ActiveRecord::Migration[8.1]
  def change
    create_table :subsite_pages do |t|
      t.references :subsite, null: false, foreign_key: true
      t.string :slug, null: false
      t.json :title_translations, null: false, default: {}
      t.json :body_translations, null: false, default: {}
      t.timestamps
    end
    add_index :subsite_pages, [:subsite_id, :slug], unique: true
  end
end
