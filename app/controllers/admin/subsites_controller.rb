# frozen_string_literal: true

module Admin
  class SubsitesController < BaseController
    before_action :load_subsite, only: %i[show edit update destroy confirm_delete]
    helper_method :back_path

    # GET /admin/subsites
    def index
      @subsites = Subsite.includes(:pages).order(:key)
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
    # Only deletes when the confirmation matches the key, so that a bare DELETE request isn't enough.
    def destroy
      unless params[:confirmation] == @subsite.key
        flash.now[:alert] = 'The text you typed does not match the subsite key, so nothing was deleted.'
        return render :confirm_delete, status: :unprocessable_content
      end

      # Count the pages before they are deleted, for the message
      page_count = @subsite.pages.size
      @subsite.destroy!
      pages_text = page_count.zero? ? ' that had no pages' : " and its #{page_count} #{'page'.pluralize(page_count)}"
      redirect_to admin_subsites_path, notice: "Deleted subsite #{@subsite.key}#{pages_text}."
    end

    # GET /admin/subsites/:subsite_key/confirm_delete
    def confirm_delete; end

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

    # Edit and delete can start from the subsites list (its links add ?from=list) or from a subsite's page.
    # The forms keep the value, so that the back link and Cancel return to where the user came from.
    def back_path
      params[:from] == 'list' ? admin_subsites_path : admin_subsite_path(@subsite.key_in_database)
    end
  end
end
