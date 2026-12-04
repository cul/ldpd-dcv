# frozen_string_literal: true

class PagesController < ApplicationController
  # GET /:locale
  def home
    # Sorted by title in the current locale, since that's the text visitors see
    @subsites = Subsite.all.sort_by { |subsite| subsite.title.to_s.downcase }
  end
end
