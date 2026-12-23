# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Subsite component proof of concept page', type: :request do
  before do
    Subsite.create!(key: 'example', supported_locales: %w[en es], title_translations: { 'en' => 'Example Subsite' })
  end

  it 'shows the component in the locale of the url' do
    get '/es/poc'
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('Resumen de la colección', 'Buscar en esta colección')
  end

  it 'shows the shared strings in English when config/locales has no translation for the language' do
    get '/fr/poc'
    expect(response.body).to include('Aperçu de la collection', 'Search this collection')
  end

  it 'renders languages that use other scripts' do
    get '/mr/poc'
    expect(response.body).to include('संग्रहाचे विहंगावलोकन')
  end
end
