# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'User sessions', type: :request do
  let(:password) { 'password123' }
  let!(:user) { User.create!(uid: 'testuser', email: 'testuser@example.com', password: password) }

  before do
    Subsite.create!(
      key: 'restricted',
      title_translations: { 'en' => 'Restricted Subsite' },
      access_restrictions: { uids: ['testuser'] }
    )
  end

  describe 'GET /users/sign_in' do
    it 'returns a 200 OK response with the login form' do
      get '/users/sign_in'
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('name="user[email]"')
      expect(response.body).to include('name="user[password]"')
    end

    it 'returns a login form that posts to /users/sign_in and keeps the locale in a hidden field' do
      get '/users/sign_in', params: { locale: 'es' }
      assert_select 'form[action="/users/sign_in"]'
      assert_select 'input[type=hidden][name=locale][value=es]'
    end
  end

  describe 'POST /users/sign_in' do
    context 'with a valid email and password' do
      before { post '/users/sign_in', params: { user: { email: user.email, password: password } } }

      it 'returns a 303 See Other redirect' do
        expect(response).to have_http_status(:see_other)
      end

      it 'returns a 200 OK response for a restricted subsite the user is allowed to view' do
        get '/en/restricted'
        expect(response).to have_http_status(:ok)
      end
    end

    context 'with invalid credentials' do
      it 'returns a 422 response with an error message for a wrong password' do
        post '/users/sign_in', params: { user: { email: user.email, password: 'wrong-password' } }
        expect(response).to have_http_status(422)
        expect(response.body).to include('Invalid email or password.')
      end

      it 'returns a 422 response with an error message for an email that has no account' do
        post '/users/sign_in', params: { user: { email: 'nobody@example.com', password: password } }
        expect(response).to have_http_status(422)
        expect(response.body).to include('Invalid email or password.')
      end

      it 'does not log the user in' do
        post '/users/sign_in', params: { user: { email: user.email, password: 'wrong-password' } }
        get '/en/restricted'
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'after being sent to sign in from a restricted subsite' do
      it 'returns a redirect response to the page that was requested, including its query string' do
        get '/en/restricted/search', params: { q: 'map' }
        post '/users/sign_in', params: { user: { email: user.email, password: password } }
        expect(response).to redirect_to('/en/restricted/search?q=map')
      end

      it 'returns a redirect response to the page in the same locale' do
        get '/es/restricted'
        post '/users/sign_in', params: { user: { email: user.email, password: password } }
        expect(response).to redirect_to('/es/restricted')
      end
    end
  end

  describe 'DELETE /users/sign_out' do
    before { sign_in user }

    it 'returns a 303 See Other redirect' do
      delete '/users/sign_out'
      expect(response).to have_http_status(:see_other)
    end

    it 'logs the user out' do
      get '/en/restricted'
      expect(response).to have_http_status(:ok)

      delete '/users/sign_out'
      get '/en/restricted'
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe 'the site header' do
    before { Subsite.create!(key: 'open', title_translations: { 'en' => 'Open Subsite' }) }

    it 'shows a Log in link, and no Log out button, when logged out' do
      get '/en/open'
      expect(response.body).to include('href="/users/sign_in')
      expect(response.body).not_to include('(Log out)')
    end

    it 'shows the uid and a Log out button, and no Log in link, when logged in' do
      sign_in user
      get '/en/open'
      expect(response.body).to include('testuser')
      expect(response.body).to include('(Log out)')
      expect(response.body).not_to include('href="/users/sign_in')
    end
  end
end
