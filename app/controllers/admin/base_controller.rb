# frozen_string_literal: true

module Admin
  # Base class for the admin section (/admin/...). Admin urls have no locale; pages are shown in the default locale.
  # Only logged in users with is_admin set can use the admin section.
  class BaseController < ApplicationController
    before_action :authenticate_user!
    before_action :require_admin_user

    private

    # Don't add a :locale to admin urls (see ApplicationController#default_url_options).
    def default_url_options
      {}
    end

    # 403 page if the logged in user is not an admin.
    def require_admin_user
      return if current_user.is_admin?

      render file: Rails.public_path.join('403.html'), status: :forbidden, layout: false
    end
  end
end
