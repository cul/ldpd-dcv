# frozen_string_literal: true

class SubsitesController < ApplicationController
  before_action :load_subsite
  before_action :authenticate_user!, if: -> { @subsite.access_restricted? }
  before_action :require_access

  # GET /:locale/:subsite_key
  # Renders the subsite's chosen home page if it has one, otherwise its search page.
  def show
    if @subsite.home_page
      @page = @subsite.home_page
      render_page
    else
      search
      render :search
    end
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
    return redirect_to subsite_path(@subsite) if @page.home_page?

    render_page
  end

  private

  # Renders @page with the view for its layout: app/views/subsites/layouts/#{layout}
  def render_page
    render "subsites/layouts/#{@page.layout}"
  end

  # A subsite's pages offer that subsite's languages; the site home page offers every subsite's languages.
  def language_menu_locales
    @subsite ? @subsite.supported_locales : Subsite.all_supported_locales
  end

  def load_subsite
    @subsite = Subsite.find_by!(key: params[:subsite_key])
  end

  # 403 page if the subsite has an access_restrictions['uids'] list that doesn't contain the logged-in user's uid.
  def require_access
    return if @subsite.accessible_by?(current_user)

    render file: Rails.public_path.join('403.html'), status: :forbidden, layout: false
  end
end
