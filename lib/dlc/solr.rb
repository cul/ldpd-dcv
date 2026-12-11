# frozen_string_literal: true

module Dlc
  # Thin wrapper around an RSolr connection to the Solr core configured in config/solr.yml.
  module Solr
    class << self
      # @return [String] the Solr core url for the current environment
      def url
        Rails.configuration.solr[:url]
      end

      # @return [RSolr::Client]
      def connection
        @connection ||= RSolr.connect(url: url)
      end

      # add(docs) adds (or replaces, by id) documents, which become searchable after a commit.
      delegate :add, :commit, to: :connection

      # Delete every document in the core. They are gone after a commit.
      def delete_all
        connection.delete_by_query('*:*')
      end

      # @return [Integer] the number of documents in the core
      def count
        connection.get('select', params: { q: '*:*', rows: 0 })['response']['numFound']
      end
    end
  end
end
