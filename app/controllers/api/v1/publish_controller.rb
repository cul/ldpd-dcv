# frozen_string_literal: true

module Api
  module V1
    class PublishController < ApplicationController
      skip_forgery_protection
      before_action :authenticate_publisher

      # PUT /api/v1/publish/:id
      def update
        render status: status, json: { 'success' => true }
      end

      # DELETE /api/v1/publish/:id
      def destroy
        render status: status, json: { 'success' => true }
      end

      private

      # Checks the "Authorization: Token token=<key>" header against publish_request_api_key.
      # Responds 401 if no token is sent and 403 if it is wrong.
      # Every request is rejected if no key is configured.
      def authenticate_publisher
        api_key = Rails.application.config.dlc[:publish_request_api_key].to_s
        authorized = authenticate_with_http_token do |token, _options|
          api_key.present? && ActiveSupport::SecurityUtils.secure_compare(token, api_key)
        end
        return if authorized

        render status: request.authorization.blank? ? :unauthorized : :forbidden,
               json: { 'error' => 'Invalid credentials' }
      end
    end
  end
end
