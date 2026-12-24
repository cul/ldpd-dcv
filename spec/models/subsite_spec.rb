# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Subsite, type: :model do
  %w[admin api new rails resque up users].each do |key|
    it "does not allow the reserved key #{key}" do
      subsite = described_class.new(key: key, title_translations: { 'en' => 'Title' })
      expect(subsite).not_to be_valid
      expect(subsite.errors[:key]).to include('is reserved')
    end
  end

  it 'only blocks the exact reserved words' do
    expect(described_class.new(key: 'news', title_translations: { 'en' => 'News' })).to be_valid
  end
end
