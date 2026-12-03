# frozen_string_literal: true

class AddHomePageToSubsites < ActiveRecord::Migration[8.1]
  def change
    # The page rendered at /:locale/:subsite_key. If the page is deleted, the subsite falls back
    # to its default home page.
    add_reference :subsites, :home_page, foreign_key: { to_table: :subsite_pages, on_delete: :nullify }
  end
end
