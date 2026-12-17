# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Publish API', type: :request do
  let(:api_key) { 'test_publish_key' }
  let(:valid_headers) { { 'Authorization' => "Token token=#{api_key}" } }

  before do
    allow(Rails.application.config).to receive(:dlc).and_return(publish_request_api_key: api_key)
  end

  %i[put delete].each do |verb|
    describe "#{verb.upcase} /api/v1/publish/:id" do
      it 'succeeds with a valid token' do
        public_send(verb, '/api/v1/publish/test:1', headers: valid_headers)

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body).to eq('success' => true)
      end

      it 'returns 401 when no token is sent' do
        public_send(verb, '/api/v1/publish/test:1')

        expect(response).to have_http_status(:unauthorized)
        expect(response.parsed_body).to eq('error' => 'Invalid credentials')
      end

      it 'returns 403 when the token is wrong' do
        public_send(verb, '/api/v1/publish/test:1', headers: { 'Authorization' => 'Token token=wrong' })

        expect(response).to have_http_status(:forbidden)
        expect(response.parsed_body).to eq('error' => 'Invalid credentials')
      end

      context 'when no key is configured' do
        let(:api_key) { '' }

        it 'rejects every request' do
          public_send(verb, '/api/v1/publish/test:1', headers: valid_headers)

          expect(response).to have_http_status(:forbidden)
        end
      end
    end
  end
end
