# frozen_string_literal: true
class AddAccessRestrictionsToSubsites < ActiveRecord::Migration[8.1]
  def change
    add_column :subsites, :access_restrictions, :json, null: false, default: {}
  end
end
