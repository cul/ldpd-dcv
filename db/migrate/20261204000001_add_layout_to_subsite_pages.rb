# frozen_string_literal: true

class AddLayoutToSubsitePages < ActiveRecord::Migration[8.1]
  def change
    # Which view in app/views/subsites/layouts/ the page renders with (see SubsitePage.layouts)
    add_column :subsite_pages, :layout, :string, null: false, default: 'standard'
  end
end
