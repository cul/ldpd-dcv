# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Resque web interface access', type: :request do
  let(:user) { User.create!(uid: 'regular-uid', email: 'regular@example.com', password: 'password123') }

  it 'redirects a logged out visitor to the login page' do
    get '/resque'
    expect(response).to redirect_to('/users/sign_in')
  end

  it 'is not available to a logged in user who is not an admin' do
    sign_in user
    get '/resque'
    expect(response).to redirect_to('/en/resque')
    follow_redirect!
    expect(response).to have_http_status(:not_found)
  end
end
