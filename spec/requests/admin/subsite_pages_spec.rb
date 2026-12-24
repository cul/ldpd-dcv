# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin subsite pages', type: :request do
  let(:admin) { User.create!(uid: 'admin-uid', email: 'admin@example.com', password: 'password123', is_admin: true) }
  let!(:subsite) do
    Subsite.create!(key: 'example', supported_locales: %w[en es], title_translations: { 'en' => 'Example Subsite' })
  end
  let!(:page) do
    subsite.pages.create!(slug: 'about', title_translations: { 'en' => 'About', 'es' => 'Acerca de' },
                          body_translations: { 'en' => '<p>About us</p>' })
  end
  let(:pages_path) { '/admin/subsites/example/pages' }

  before { sign_in admin }

  describe 'GET /admin/subsites/:subsite_key/pages' do
    it 'lists the pages with links to view, edit and delete them' do
      get pages_path
      expect(response).to have_http_status(:ok)
      assert_select 'a[href=?]', "#{pages_path}/about", text: 'about'
      assert_select 'a[href=?]', "/#{I18n.default_locale}/example/about", text: 'View page'
      assert_select 'a[href=?]', "#{pages_path}/about/edit", text: 'Edit'
      assert_select 'form[action=?]', "#{pages_path}/about" do
        assert_select 'input[name=_method][value=delete]'
      end
    end

    it 'says when the subsite has no pages' do
      page.destroy!
      get pages_path
      expect(response.body).to include('This subsite has no pages yet.')
    end

    it 'does not list the pages of another subsite' do
      other = Subsite.create!(key: 'other', title_translations: { 'en' => 'Other' })
      other.pages.create!(slug: 'secret', title_translations: { 'en' => 'Secret' })
      get pages_path
      expect(response.body).not_to include('secret')
    end
  end

  describe 'GET /admin/subsites/:subsite_key/pages/:slug' do
    it 'shows the page in each language, with the body as text' do
      get "#{pages_path}/about"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Acerca de')
      expect(response.body).to include('&lt;p&gt;About us&lt;/p&gt;')
    end

    it 'returns a 404 for a page that does not exist' do
      get "#{pages_path}/nope"
      expect(response).to have_http_status(:not_found)
    end

    it 'returns a 404 for a page of another subsite' do
      Subsite.create!(key: 'other', title_translations: { 'en' => 'Other' })
      get '/admin/subsites/other/pages/about'
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'GET new and edit' do
    it 'shows a title and a body field for each language of the subsite' do
      get "#{pages_path}/new"
      expect(response).to have_http_status(:ok)
      %w[en es].each do |locale|
        assert_select 'input[name=?]', "subsite_page[title_translations][#{locale}]"
        assert_select 'textarea[name=?]', "subsite_page[body_translations][#{locale}]"
      end
    end

    it 'offers the layouts of the model' do
      get "#{pages_path}/new"
      assert_select 'select[name=?] option', 'subsite_page[layout]', count: SubsitePage.layouts.size
    end

    it 'fills the form with the page' do
      get "#{pages_path}/about/edit"
      expect(response).to have_http_status(:ok)
      assert_select 'form[action=?]', "#{pages_path}/about"
      assert_select 'input[name=?][value=?]', 'subsite_page[slug]', 'about'
    end
  end

  describe 'POST /admin/subsites/:subsite_key/pages' do
    let(:valid_params) do
      { subsite_page: { slug: 'contact', layout: 'standard',
                        title_translations: { en: 'Contact', es: '' }, body_translations: { en: '<p>Hi</p>' } } }
    end

    it 'creates the page' do
      expect { post pages_path, params: valid_params }.to change(SubsitePage, :count).by(1)
      expect(response).to redirect_to("#{pages_path}/contact")
    end

    it 'leaves out blank translations' do
      post pages_path, params: valid_params
      created = subsite.pages.find_by!(slug: 'contact')
      expect(created.title_translations).to eq('en' => 'Contact')
      expect(created.body_translations).to eq('en' => '<p>Hi</p>')
    end

    it 'allows a slug that another subsite already uses' do
      other = Subsite.create!(key: 'other', title_translations: { 'en' => 'Other' })
      expect {
        post '/admin/subsites/other/pages',
             params: { subsite_page: { slug: 'about', title_translations: { en: 'About' } } }
      }.to change(other.pages, :count).by(1)
    end

    {
      'the reserved slug search' => 'search',
      'the reserved slug new' => 'new',
      'a slug the subsite already has' => 'about',
      'a slug with invalid characters' => 'Bad Slug'
    }.each do |description, slug|
      it "does not create a page with #{description}" do
        expect {
          post pages_path, params: { subsite_page: { slug: slug, title_translations: { en: 'Title' } } }
        }.not_to change(SubsitePage, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('This page could not be saved')
      end
    end

    it 'does not create a page without a title in the default language' do
      expect {
        post pages_path, params: { subsite_page: { slug: 'contact', title_translations: { en: '', es: 'Contacto' } } }
      }.not_to change(SubsitePage, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'ignores a subsite_id parameter' do
      other = Subsite.create!(key: 'other', title_translations: { 'en' => 'Other' })
      post pages_path,
           params: { subsite_page: { slug: 'contact', subsite_id: other.id, title_translations: { en: 'Contact' } } }
      expect(subsite.pages.find_by(slug: 'contact')).to be_present
      expect(other.pages).to be_empty
    end
  end

  describe 'PATCH /admin/subsites/:subsite_key/pages/:slug' do
    it 'updates the page, including its slug and layout' do
      patch "#{pages_path}/about",
            params: { subsite_page: { slug: 'about-us', layout: 'subsite_home',
                                      title_translations: { en: 'About us' } } }
      expect(response).to redirect_to("#{pages_path}/about-us")
      expect(page.reload).to have_attributes(slug: 'about-us', layout: 'subsite_home')
      expect(page.title_translations['en']).to eq('About us')
    end

    it 'does not update the page with a layout that is not allowed' do
      patch "#{pages_path}/about", params: { subsite_page: { layout: 'bogus', title_translations: { en: 'About' } } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(page.reload.layout).to eq('standard')
    end

    it 'keeps the form pointing at the saved slug when a slug change fails' do
      patch "#{pages_path}/about", params: { subsite_page: { slug: 'Bad Slug', title_translations: { en: 'About' } } }
      expect(response).to have_http_status(:unprocessable_content)
      assert_select 'form[action=?]', "#{pages_path}/about"
      expect(page.reload.slug).to eq('about')
    end

    it 'does not rename a page to a reserved slug' do
      patch "#{pages_path}/about", params: { subsite_page: { slug: 'new', title_translations: { en: 'About' } } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(page.reload.slug).to eq('about')
    end
  end

  describe 'DELETE /admin/subsites/:subsite_key/pages/:slug' do
    it 'deletes the page' do
      expect { delete "#{pages_path}/about" }.to change(SubsitePage, :count).by(-1)
      expect(response).to redirect_to(pages_path)
      expect(flash[:notice]).to eq('Deleted page about.')
    end

    it 'deletes the home page of the subsite and leaves the subsite without one' do
      subsite.update!(home_page: page)
      expect { delete "#{pages_path}/about" }.to change(SubsitePage, :count).by(-1)
      expect(subsite.reload.home_page).to be_nil
    end

    it 'does not delete a page of another subsite' do
      Subsite.create!(key: 'other', title_translations: { 'en' => 'Other' })
      expect { delete '/admin/subsites/other/pages/about' }.not_to change(SubsitePage, :count)
      expect(response).to have_http_status(:not_found)
    end
  end
end
