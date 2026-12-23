# frozen_string_literal: true

require 'rails_helper'

RSpec.describe MyModule::SubsiteComponent, type: :component do
  include ViewComponent::TestHelpers

  let!(:subsite) do
    Subsite.create!(key: 'example', supported_locales: %w[en es],
                    title_translations: { 'en' => 'Example Subsite', 'es' => 'Subsitio de ejemplo' },
                    description_translations: { 'en' => 'An example subsite.' })
  end

  def render_component(locale = :en)
    I18n.with_locale(locale) { render_inline(described_class.new(subsite: subsite)) }
  end

  def render_text(locale = :en)
    render_component(locale).text
  end

  def add_pages(count)
    count.times do |index|
      subsite.pages.create!(slug: "page-#{index}", title_translations: { 'en' => "Page #{index}" })
    end
  end

  describe 'strings from the sidecar files' do
    it 'renders the English strings' do
      expect(render_text(:en)).to include('Collection overview', 'This collection has no pages.')
    end

    it 'renders the Spanish strings' do
      expect(render_text(:es)).to include('Resumen de la colección', 'Esta colección no tiene páginas.')
    end

    { 0 => 'This collection has no pages.', 1 => 'This collection has 1 page.',
      2 => 'This collection has 2 pages.' }.each do |count, sentence|
      it "uses the plural form for #{count} pages" do
        add_pages(count)
        expect(render_text).to include(sentence)
      end
    end

    it 'renders the markup in a key that ends in _html' do
      expect(render_component.css('strong').text).to eq('Search')
    end

    it 'falls back to English for a string that is missing in Spanish' do
      expect(render_text(:es)).to include('English only')
    end

    it 'renders every language without a missing translation' do
      %w[en es fr de mr hi te ta].each do |locale|
        expect(render_component(locale).to_html).not_to include('translation missing')
      end
    end

    it 'keeps the sidecar strings out of the global translations' do
      expect(I18n.t('my_module.subsite_component.eyebrow', locale: :en, default: 'missing')).to eq('missing')
    end
  end

  describe 'shared strings from config/locales' do
    it 'uses the shared strings in the current locale' do
      expect(render_text(:es)).to include('Buscar en esta colección', 'Inicio')
    end

    it 'shows each language name written in that language' do
      expect(render_text).to include('English', 'Español')
    end
  end

  describe 'subsite content' do
    it 'shows the title and description in the current locale' do
      expect(render_text(:en)).to include('Example Subsite', 'An example subsite.')
      expect(render_text(:es)).to include('Subsitio de ejemplo')
    end

    it 'says so when the subsite has no description' do
      subsite.update!(description_translations: {})
      expect(render_text).to include('This collection has no description yet.')
    end
  end
end
