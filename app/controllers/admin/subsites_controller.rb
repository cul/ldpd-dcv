# frozen_string_literal: true

module Admin
  class SubsitesController < BaseController
    before_action :load_subsite, only: %i[show edit update destroy]

    # GET /admin/subsites
    def index
      @subsites = Subsite.order(:key)
    end

    # GET /admin/subsites/:subsite_key
    def show; end

    # GET /admin/subsites/new
    def new
      @subsite = Subsite.new
    end

    # POST /admin/subsites
    def create
      @subsite = Subsite.new(subsite_params)
      if @subsite.save
        redirect_to admin_subsite_path(@subsite), notice: "Created subsite #{@subsite.key}."
      else
        render :new, status: :unprocessable_content
      end
    end

    # GET /admin/subsites/:subsite_key/edit
    def edit; end

    # PATCH/PUT /admin/subsites/:subsite_key
    def update
      if @subsite.update(subsite_params)
        redirect_to admin_subsite_path(@subsite), notice: "Updated subsite #{@subsite.key}."
      else
        render :edit, status: :unprocessable_content
      end
    end

    # DELETE /admin/subsites/:subsite_key
    def destroy
      @subsite.destroy!
      redirect_to admin_subsites_path, notice: "Deleted subsite #{@subsite.key} and its pages."
    end

    private

    def load_subsite
      @subsite = Subsite.find_by!(key: params[:subsite_key])
    end

    def subsite_params
      permitted = params.expect(
        subsite: [:key, :supported_locales_text, :search_filters_json, :restricted_uids_text, :home_page_id,
                  { title_translations: {}, description_translations: {} }]
      ).to_h
      # Drop blank translations so those languages fall back to the default locale
      %w[title_translations description_translations].each do |attribute|
        permitted[attribute] = permitted[attribute].compact_blank if permitted.key?(attribute)
      end
      permitted
    end
  end
end
