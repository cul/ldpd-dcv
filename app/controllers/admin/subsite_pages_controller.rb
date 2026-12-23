# frozen_string_literal: true

module Admin
  # Manages the pages of a subsite: /admin/subsites/:subsite_key/pages
  class SubsitePagesController < BaseController
    before_action :load_subsite
    before_action :load_page, only: %i[show edit update destroy]

    # GET /admin/subsites/:subsite_key/pages
    def index
      @pages = @subsite.pages
    end

    # GET /admin/subsites/:subsite_key/pages/:slug
    def show; end

    # GET /admin/subsites/:subsite_key/pages/new
    def new
      @page = @subsite.pages.build
    end

    # POST /admin/subsites/:subsite_key/pages
    def create
      @page = @subsite.pages.build(page_params)
      if @page.save
        redirect_to admin_subsite_page_path(@subsite, @page), notice: "Created page #{@page.slug}."
      else
        render :new, status: :unprocessable_content
      end
    end

    # GET /admin/subsites/:subsite_key/pages/:slug/edit
    def edit; end

    # PATCH/PUT /admin/subsites/:subsite_key/pages/:slug
    def update
      if @page.update(page_params)
        redirect_to admin_subsite_page_path(@subsite, @page), notice: "Updated page #{@page.slug}."
      else
        render :edit, status: :unprocessable_content
      end
    end

    # DELETE /admin/subsites/:subsite_key/pages/:slug
    def destroy
      @page.destroy!
      redirect_to admin_subsite_pages_path(@subsite), notice: "Deleted page #{@page.slug}."
    end

    private

    def load_subsite
      @subsite = Subsite.find_by!(key: params[:subsite_subsite_key])
    end

    # Looked up through the subsite, so a page of another subsite is a 404
    def load_page
      @page = @subsite.pages.find_by!(slug: params[:slug])
    end

    def page_params
      permitted = params.expect(subsite_page: [:slug, :layout, { title_translations: {}, body_translations: {} }]).to_h
      # Drop blank translations so those languages fall back to the default locale
      %w[title_translations body_translations].each do |attribute|
        permitted[attribute] = permitted[attribute].compact_blank if permitted.key?(attribute)
      end
      permitted
    end
  end
end
