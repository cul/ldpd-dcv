# frozen_string_literal: true

module Api
  module V1
    class BaseController < ActionController::API
      # Unlike ActionController::Base, ActionController::API does not include
      # the token authentication methods by default, so including them here to make them available to subclasses.
      include ActionController::HttpAuthentication::Token::ControllerMethods
    end
  end
end
