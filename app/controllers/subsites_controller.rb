# frozen_string_literal: true

class SubsitesController < ApplicationController
  before_action :load_subsite, except: :index

  # GET /:locale
  def index
    # Sorted by title in the current locale, since that's the text visitors see
    @subsites = Subsite.all.sort_by { |subsite| subsite.title.to_s.downcase }
  end

  # GET /:locale/:subsite_key
  # Renders the subsite's chosen home page if it has one, otherwise the default subsite home page.
  def show
    return if @subsite.home_page.nil?

    @page = @subsite.home_page
    render :page
  end

  # GET /:locale/:subsite_key/search
  def search
    @query = params[:q].to_s.strip
    # Filters fixed by the subsite's configuration; every search in this subsite is limited by them.
    @search_filters = @subsite.search_filters
  end

  # GET /:locale/:subsite_key/:slug
  def page
    @page = @subsite.pages.find_by!(slug: params[:slug])
    # Serve the home page at a single url. Not a permanent redirect, since the home page can change.
    redirect_to subsite_path(@subsite) if @page.home_page?
  end

  private

  # A subsite's pages offer that subsite's languages; the site home page offers every subsite's languages.
  def language_menu_locales
    @subsite ? @subsite.supported_locales : Subsite.all_supported_locales
  end

  def load_subsite
    @subsite = Subsite.find_by!(key: params[:subsite_key])
  end
end
