# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Admin subsite access restrictions', type: :request do
  let!(:subsite) do
    Subsite.create!(
      key: 'example',
      title_translations: { 'en' => 'Example Subsite' },
      access_restrictions: { uids: %w[existing-uid] }
    )
  end
  let(:user) { User.create!(uid: 'admin-uid', email: 'admin@example.com', password: 'password123', is_admin: true) }

  before { sign_in user }

  it 'shows the restricted uids on the edit form' do
    get '/admin/subsites/example/edit'
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('existing-uid')
  end

  it 'shows the restricted uids on the show page' do
    get '/admin/subsites/example'
    expect(response.body).to include('Restricted to UIDs:').and include('existing-uid')
  end

  it 'saves uids separated by newlines, spaces or commas, dropping duplicates' do
    patch '/admin/subsites/example', params: { subsite: { restricted_uids_text: "abc123\r\ndef456, ghi789 abc123\n" } }
    expect(response).to redirect_to('/admin/subsites/example')
    expect(subsite.reload.access_restrictions).to eq('uids' => %w[abc123 def456 ghi789])
  end

  it 'makes the subsite public when the uids are cleared' do
    patch '/admin/subsites/example', params: { subsite: { restricted_uids_text: "  \r\n" } }
    expect(subsite.reload.access_restrictions).to eq({})
    expect(subsite).not_to be_access_restricted
  end

  it 'leaves the restrictions unchanged when the field is not submitted' do
    patch '/admin/subsites/example', params: { subsite: { key: 'example' } }
    expect(subsite.reload.restricted_uids).to eq(%w[existing-uid])
  end

  it 'saves uids when creating a subsite' do
    post '/admin/subsites', params: {
      subsite: { key: 'new-one', title_translations: { en: 'New' }, restricted_uids_text: 'abc123' }
    }
    expect(Subsite.find_by!(key: 'new-one').restricted_uids).to eq(%w[abc123])
  end
end
