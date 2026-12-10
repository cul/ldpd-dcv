# frozen_string_literal: true

module Dlc
  module Solr
    # Indexes a directory of JSON files of Solr documents, such as the ones written by the old DLC app's
    # dcv:index:export rake task. Each file holds either an array of documents (an object's document
    # followed by any structMetadata proxy documents) or a single document.
    class FixtureLoader
      Result = Struct.new(:files_loaded, :docs_indexed, :failures, keyword_init: true)

      attr_reader :dir

      # @param dir [String, Pathname] directory of *.json files
      # @param solr [#add, #commit, #delete_all] defaults to Dlc::Solr
      # @param out [IO] where progress is written
      def initialize(dir, solr: Dlc::Solr, out: $stdout)
        @dir = dir.to_s
        @solr = solr
        @out = out
      end

      # @return [Array<String>] paths of the *.json files in dir, sorted
      def files
        Dir.glob(File.join(dir, '*.json')).sort
      end

      # @param path [String]
      # @return [Array<Hash>] the documents in the file, without null-valued fields
      # @raise [ArgumentError, JSON::ParserError] if the file is not a document or an array of documents
      def documents_from(path)
        data = JSON.parse(File.read(path))
        docs = data.is_a?(Hash) ? [data] : data
        validate_documents!(docs)
        docs.map(&:compact)
      end

      # Index every file in dir, one Solr request per file, then commit. A file that cannot be read,
      # or that Solr rejects, is reported and skipped. Running it again is safe, because Solr replaces
      # documents that have the same id.
      # @param clear [Boolean] delete every document in the core first
      # @return [Result]
      def run(clear: false)
        @solr.delete_all if clear
        result = Result.new(files_loaded: 0, docs_indexed: 0, failures: [])
        files.each { |path| load_file(path, result) }
        @solr.commit
        result
      end

      private

      def validate_documents!(docs)
        unless docs.is_a?(Array) && docs.any? && docs.all?(Hash)
          raise ArgumentError, 'expected a JSON object or a non-empty array of JSON objects'
        end
        raise ArgumentError, 'every document needs an id' unless docs.all? { |doc| doc['id'].present? }
      end

      def load_file(path, result)
        docs = documents_from(path)
        @solr.add(docs)
        result.files_loaded += 1
        result.docs_indexed += docs.length
        @out.puts "Indexed #{docs.length} document(s) from #{File.basename(path)}"
      rescue RSolr::Error::ConnectionRefused
        # A SystemCallError too, but Solr being down is not a problem with this file: stop the whole run.
        raise
      rescue JSON::ParserError, ArgumentError, SystemCallError, RSolr::Error::Http => e
        report_failure(path, e.respond_to?(:response) ? solr_error_message(e) : e.message, result)
      end

      def report_failure(path, message, result)
        result.failures << "#{File.basename(path)}: #{message}"
        @out.puts "Skipped #{File.basename(path)}: #{message}"
      end

      # Solr's own explanation of why it rejected a request, rather than RSolr's full request dump.
      def solr_error_message(error)
        JSON.parse(error.response[:body]).dig('error', 'msg') || error.message
      rescue StandardError
        error.message.lines.first.to_s.strip
      end
    end
  end
end
