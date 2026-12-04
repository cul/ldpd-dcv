# frozen_string_literal: true

module Admin
  # Base class for the admin section (/admin/...). Admin urls have no locale; pages are shown in the default locale.
  # TODO: Add authentication. Anyone can currently create, edit and delete records here.
  class BaseController < ApplicationController
    private

    # Don't add a :locale to admin urls (see ApplicationController#default_url_options).
    def default_url_options
      {}
    end
  end
end
