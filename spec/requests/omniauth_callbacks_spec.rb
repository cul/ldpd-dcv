# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Columbia CAS login callback', type: :request do
  let(:uid) { 'abc123' }
  let(:ticket) { 'ST-12345-example-ticket' }
  let(:callback_path) { '/users/auth/columbia_cas/callback' }

  around do |example|
    original_test_mode_value = OmniAuth.config.test_mode
    OmniAuth.config.test_mode = true
    example.run
    OmniAuth.config.test_mode = original_test_mode_value
  end

  before do
    allow(Omniauth::Cul::ColumbiaCas).to receive(:validation_callback).and_return([uid, []])

    Subsite.create!(
      key: 'restricted',
      title_translations: { 'en' => 'Restricted Subsite' },
      access_restrictions: { uids: [uid] }
    )
  end

  describe 'GET /users/auth/columbia_cas/callback' do
    context 'when CAS validates the ticket for a uid that already has an account' do
      before { User.create!(uid: uid, email: 'existing@example.com', password: 'password123') }

      it 'returns a 200 OK response for a restricted subsite that lists the uid of the user' do
        get callback_path, params: { ticket: ticket }
        get '/en/restricted'
        expect(response).to have_http_status(:ok)
      end

      it 'returns a redirect response to the restricted page the user originally requested' do
        get '/en/restricted'
        get callback_path, params: { ticket: ticket }
        expect(response).to redirect_to('/en/restricted')
      end

      it 'does not create another account' do
        expect { get callback_path, params: { ticket: ticket } }.not_to change(User, :count)
      end
    end

    context 'when CAS validates the ticket for a uid that does not have an account yet' do
      it 'creates an account with the uid and a columbia.edu email address' do
        expect { get callback_path, params: { ticket: ticket } }.to change(User, :count).by(1)
        expect(User.find_by!(uid: uid).email).to eq("#{uid}@columbia.edu")
      end

      it 'returns a 200 OK response for a restricted subsite that lists the uid of the new user' do
        get callback_path, params: { ticket: ticket }
        get '/en/restricted'
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when the ticket cannot be validated' do
      before do
        allow(Omniauth::Cul::ColumbiaCas).to receive(:validation_callback).and_raise(
          Omniauth::Cul::Exceptions::CasTicketValidationError, 'Invalid CAS ticket'
        )
      end

      it 'returns a redirect response with an error message' do
        get callback_path, params: { ticket: ticket }
        expect(response).to have_http_status(:redirect)
        expect(flash[:alert]).to include('CAS login validation failed')
      end

      it 'does not create an account' do
        expect { get callback_path, params: { ticket: ticket } }.not_to change(User, :count)
      end

      it 'returns a redirect response to the sign in page for a restricted subsite, even if the uid has an account' do
        User.create!(uid: uid, email: 'existing@example.com', password: 'password123')

        get callback_path, params: { ticket: ticket }
        get '/en/restricted'
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    it 'validates the ticket against the callback url, including the locale' do
      get callback_path, params: { ticket: ticket, locale: 'es' }
      expect(Omniauth::Cul::ColumbiaCas).to have_received(:validation_callback)
        .with(ticket, a_string_including("#{callback_path}?locale=es"))
    end
  end
end
