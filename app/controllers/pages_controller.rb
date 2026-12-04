# frozen_string_literal: true

class PagesController < ApplicationController
  before_action :load_collections_subsite, only: :home

  # GET /:locale
  def home
    # Sorted by title in the current locale, since that's the text visitors see
    @subsites = Subsite.all.sort_by { |subsite| subsite.title.to_s.downcase }
  end

  private

  def load_collections_subsite
    @subsite = Subsite.find_by!(key: 'collections')
  end
end
