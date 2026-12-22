# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin subsite deletion', type: :request do
  let(:admin) { User.create!(uid: 'admin-uid', email: 'admin@example.com', password: 'password123', is_admin: true) }
  let!(:subsite) { Subsite.create!(key: 'example', title_translations: { 'en' => 'Example Subsite' }) }
  let(:mismatch_message) { 'The text you typed does not match the subsite key, so nothing was deleted.' }

  before { sign_in admin }

  def create_page(slug)
    subsite.pages.create!(slug: slug, title_translations: { 'en' => slug })
  end

  describe 'GET /admin/subsites/:subsite_key/confirm_delete' do
    it 'asks the user to type the subsite key' do
      get '/admin/subsites/example/confirm_delete'
      expect(response).to have_http_status(:ok)
      assert_select 'form[action=?]', '/admin/subsites/example' do
        assert_select 'input[name=confirmation]'
      end
    end

    it 'says when the subsite has no pages' do
      get '/admin/subsites/example/confirm_delete'
      expect(response.body).to include('the subsite <code>example</code> that has no pages.')
    end

    it 'says that one page will be deleted' do
      create_page('about')
      get '/admin/subsites/example/confirm_delete'
      expect(response.body).to include('the subsite <code>example</code> and its 1 page.')
    end

    it 'says how many pages will be deleted' do
      create_page('about')
      create_page('contact')
      get '/admin/subsites/example/confirm_delete'
      expect(response.body).to include('the subsite <code>example</code> and its 2 pages.')
    end
  end

  describe 'DELETE /admin/subsites/:subsite_key' do
    it 'deletes the subsite when the confirmation is its key' do
      expect {
        delete '/admin/subsites/example', params: { confirmation: 'example' }
      }.to change(Subsite, :count).by(-1)
      expect(response).to redirect_to('/admin/subsites')
    end

    it 'deletes the pages of the subsite' do
      create_page('about')
      create_page('contact')
      expect {
        delete '/admin/subsites/example', params: { confirmation: 'example' }
      }.to change(SubsitePage, :count).by(-2)
    end

    it 'deletes a subsite whose home page is one of its pages' do
      subsite.update!(home_page: create_page('about'))
      expect {
        delete '/admin/subsites/example', params: { confirmation: 'example' }
      }.to change(Subsite, :count).by(-1)
    end

    { 0 => 'that had no pages', 1 => 'and its 1 page', 2 => 'and its 2 pages' }.each do |count, text|
      it "describes #{count} deleted pages in the message" do
        count.times { |index| create_page("page-#{index}") }
        delete '/admin/subsites/example', params: { confirmation: 'example' }
        expect(flash[:notice]).to eq("Deleted subsite example #{text}.")
      end
    end

    { 'a different text' => 'wrong', 'the key in a different case' => 'EXAMPLE',
      'blank' => '' }.each do |description, text|
      it "does not delete the subsite when the confirmation is #{description}" do
        expect {
          delete '/admin/subsites/example', params: { confirmation: text }
        }.not_to change(Subsite, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include(mismatch_message)
      end
    end

    it 'does not delete the subsite when there is no confirmation' do
      expect { delete '/admin/subsites/example' }.not_to change(Subsite, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'keeps the pages of the subsite when the confirmation is wrong' do
      create_page('about')
      expect {
        delete '/admin/subsites/example', params: { confirmation: 'wrong' }
      }.not_to change(SubsitePage, :count)
    end
  end
end
