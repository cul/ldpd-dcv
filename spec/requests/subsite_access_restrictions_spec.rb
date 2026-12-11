# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Subsite access restrictions', type: :request do
  let(:allowed_user) { User.create!(uid: 'allowed-uid', email: 'allowed@example.com', password: 'password123') }
  let(:another_allowed_user) do
    User.create!(uid: 'another-allowed-uid', email: 'another-allowed@example.com', password: 'password123')
  end
  let(:unlisted_user) { User.create!(uid: 'unlisted-uid', email: 'unlisted@example.com', password: 'password123') }
  let(:access_restrictions) { {} }

  subsite_paths = %w[/en/example /en/example/search /en/example/about]

  before do
    subsite = Subsite.create!(
      key: 'example',
      title_translations: { 'en' => 'Example Subsite' },
      access_restrictions: access_restrictions
    )
    subsite.pages.create!(
      slug: 'about',
      title_translations: { 'en' => 'About' },
      body_translations: { 'en' => '<p>About this subsite.</p>' }
    )
  end

  context 'when the subsite has no restrictions' do
    subsite_paths.each do |path|
      it "returns a 200 OK response for #{path} when logged out" do
        get path
        expect(response).to have_http_status(:ok)
      end
    end

    it 'returns a 200 OK response when logged in' do
      sign_in unlisted_user
      get '/en/example'
      expect(response).to have_http_status(:ok)
    end
  end

  context 'when the uids list is empty' do
    let(:access_restrictions) { { uids: [] } }

    it 'returns a 200 OK response when logged out, since the subsite is not restricted' do
      get '/en/example'
      expect(response).to have_http_status(:ok)
    end

    it 'returns a 200 OK response when logged in' do
      sign_in unlisted_user
      get '/en/example'
      expect(response).to have_http_status(:ok)
    end
  end

  context 'when the subsite is restricted to listed uids' do
    let(:access_restrictions) { { uids: %w[allowed-uid another-allowed-uid] } }

    subsite_paths.each do |path|
      it "returns a redirect response to the sign in page for #{path} when logged out" do
        get path
        expect(response).to redirect_to(new_user_session_path)
      end

      it "returns a 200 OK response for #{path} to every listed user" do
        [allowed_user, another_allowed_user].each do |user|
          sign_in user
          get path
          expect(response).to have_http_status(:ok)
          sign_out user
        end
      end

      it "returns a 403 Forbidden response with the access denied page for #{path} to an unlisted user" do
        sign_in unlisted_user
        get path
        expect(response).to have_http_status(:forbidden)
        expect(response.body).to include('You do not have access to this page.')
      end
    end

    it 'returns a redirect response to the sign in page in other locales too' do
      get '/es/example'
      expect(response).to redirect_to(new_user_session_path)
    end

    it 'returns a 200 OK response for other, unrestricted subsites' do
      Subsite.create!(key: 'open', title_translations: { 'en' => 'Open Subsite' })
      get '/en/open'
      expect(response).to have_http_status(:ok)
    end

    context 'with a home page' do
      before do
        subsite = Subsite.find_by!(key: 'example')
        home_page = subsite.pages.create!(
          slug: 'welcome',
          layout: :subsite_home,
          title_translations: { 'en' => 'Welcome' },
          body_translations: { 'en' => '<p>Welcome.</p>' }
        )
        subsite.update!(home_page: home_page)
      end

      %w[/en/example /en/example/welcome].each do |path|
        it "returns a redirect response to the sign in page for #{path} when logged out" do
          get path
          expect(response).to redirect_to(new_user_session_path)
        end
      end

      it 'returns a 200 OK response for the home page to a listed user' do
        sign_in allowed_user
        get '/en/example'
        expect(response).to have_http_status(:ok)
      end
    end
  end

  it 'returns a 404 Not Found response for a subsite that does not exist' do
    get '/en/does-not-exist'
    expect(response).to have_http_status(:not_found)
  end
end
