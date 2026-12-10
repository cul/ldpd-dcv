# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Dlc::Solr do
  let(:connection) { instance_double(RSolr::Client) }

  # The connection is memoized on the module, so start and end every example without one.
  around do |example|
    described_class.instance_variable_set(:@connection, nil)
    example.run
    described_class.instance_variable_set(:@connection, nil)
  end

  describe '.url' do
    it 'is the url configured for the current environment in config/solr.yml' do
      expect(described_class.url).to eq(Rails.configuration.solr[:url])
    end
  end

  describe '.connection' do
    before { allow(RSolr).to receive(:connect).and_return(connection) }

    it 'connects to the configured url' do
      expect(described_class.connection).to be(connection)
      expect(RSolr).to have_received(:connect).with(url: described_class.url)
    end

    it 'reuses one connection' do
      2.times { described_class.connection }
      expect(RSolr).to have_received(:connect).once
    end
  end

  context 'with a connection' do
    before { allow(described_class).to receive(:connection).and_return(connection) }

    describe '.add' do
      it 'sends the documents to Solr' do
        docs = [{ 'id' => 'cul:123' }]
        allow(connection).to receive(:add)
        described_class.add(docs)
        expect(connection).to have_received(:add).with(docs)
      end
    end

    describe '.commit' do
      it 'commits' do
        allow(connection).to receive(:commit)
        described_class.commit
        expect(connection).to have_received(:commit)
      end
    end

    describe '.delete_all' do
      it 'deletes every document' do
        allow(connection).to receive(:delete_by_query)
        described_class.delete_all
        expect(connection).to have_received(:delete_by_query).with('*:*')
      end
    end

    describe '.count' do
      it "returns the core's document count" do
        allow(connection).to receive(:get)
          .with('select', params: { q: '*:*', rows: 0 })
          .and_return({ 'response' => { 'numFound' => 311, 'docs' => [] } })
        expect(described_class.count).to eq(311)
      end
    end
  end
end
