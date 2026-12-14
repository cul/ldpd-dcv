# frozen_string_literal: true

# Mitigate CVE-2015-9284: only allow OmniAuth login requests that carry a valid Rails CSRF token.
OmniAuth.config.request_validation_phase = OmniAuth::AuthenticityTokenProtection.new(key: :_csrf_token)
