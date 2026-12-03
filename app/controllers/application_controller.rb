# frozen_string_literal: true

class ApplicationController < ActionController::Base
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes

  around_action :switch_locale

  private

  # The :locale url segment is already restricted to ISO 639-1 codes by the route constraint.
  def switch_locale(&)
    I18n.with_locale(params[:locale] || I18n.default_locale, &)
  end

  # Keep the current locale in every generated url.
  def default_url_options
    { locale: I18n.locale }
  end
end
