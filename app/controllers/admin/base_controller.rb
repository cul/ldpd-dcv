# frozen_string_literal: true

module Admin
  # Base class for the admin section (/admin/...). Admin urls have no locale; pages are shown in the default locale.
  class BaseController < ApplicationController
    before_action :authenticate_user!

    private

    # Don't add a :locale to admin urls (see ApplicationController#default_url_options).
    def default_url_options
      {}
    end
  end
end
