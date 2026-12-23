# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin authentication', type: :request do
  let(:user) { User.create!(uid: 'regular-uid', email: 'regular@example.com', password: 'password123') }
  let(:admin) { User.create!(uid: 'admin-uid', email: 'admin@example.com', password: 'password123', is_admin: true) }

  admin_requests = [
    [:get, '/admin/subsites'],
    [:get, '/admin/subsites/new'],
    [:get, '/admin/subsites/example'],
    [:get, '/admin/subsites/example/edit'],
    [:get, '/admin/subsites/example/confirm_delete'],
    [:post, '/admin/subsites'],
    [:patch, '/admin/subsites/example'],
    [:delete, '/admin/subsites/example'],
    [:get, '/admin/subsites/example/pages'],
    [:get, '/admin/subsites/example/pages/new'],
    [:get, '/admin/subsites/example/pages/about'],
    [:get, '/admin/subsites/example/pages/about/edit'],
    [:post, '/admin/subsites/example/pages'],
    [:patch, '/admin/subsites/example/pages/about'],
    [:delete, '/admin/subsites/example/pages/about']
  ]

  before do
    subsite = Subsite.create!(key: 'example', title_translations: { 'en' => 'Example Subsite' })
    subsite.pages.create!(slug: 'about', title_translations: { 'en' => 'About' })
  end

  context 'when logged out' do
    admin_requests.each do |verb, path|
      it "redirects #{verb.upcase} #{path} to the sign in page" do
        public_send(verb, path)
        expect(response).to redirect_to(new_user_session_path)
      end
    end

    it 'does not create a subsite' do
      expect {
        post '/admin/subsites', params: { subsite: { key: 'new-one', title_translations: { en: 'New' } } }
      }.not_to change(Subsite, :count)
    end

    it 'does not delete a subsite' do
      expect {
        delete '/admin/subsites/example', params: { confirmation: 'example' }
      }.not_to change(Subsite, :count)
    end

    it 'does not delete a page' do
      expect { delete '/admin/subsites/example/pages/about' }.not_to change(SubsitePage, :count)
    end
  end

  context 'when logged in as a user who is not an admin' do
    before { sign_in user }

    admin_requests.each do |verb, path|
      it "returns a 403 Forbidden response for #{verb.upcase} #{path}" do
        public_send(verb, path)
        expect(response).to have_http_status(:forbidden)
      end
    end

    it 'does not create a subsite' do
      expect {
        post '/admin/subsites', params: { subsite: { key: 'new-one', title_translations: { en: 'New' } } }
      }.not_to change(Subsite, :count)
    end

    it 'does not delete a subsite' do
      expect {
        delete '/admin/subsites/example', params: { confirmation: 'example' }
      }.not_to change(Subsite, :count)
    end

    it 'does not delete a page' do
      expect { delete '/admin/subsites/example/pages/about' }.not_to change(SubsitePage, :count)
    end
  end

  context 'when logged in as an admin' do
    before { sign_in admin }

    admin_requests.select { |verb, _path| verb == :get }.each do |verb, path|
      it "returns a 200 OK response for #{verb.upcase} #{path}" do
        public_send(verb, path)
        expect(response).to have_http_status(:ok)
      end
    end

    it 'lets an admin delete a subsite' do
      expect { delete '/admin/subsites/example', params: { confirmation: 'example' } }.to change(Subsite, :count).by(-1)
      expect(response).to redirect_to('/admin/subsites')
    end

    it 'lets an admin delete a page' do
      expect { delete '/admin/subsites/example/pages/about' }.to change(SubsitePage, :count).by(-1)
      expect(response).to redirect_to('/admin/subsites/example/pages')
    end
  end
end
