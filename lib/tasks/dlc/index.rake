# frozen_string_literal: true

namespace :dlc do
  namespace :index do
    # Index the JSON Solr documents in a directory (by default spec/fixtures/solr_docs) into the Solr core in
    # config/solr.yml. Each file holds an array of documents, as written by the old DLC app's
    # dcv:index:export rake task, or a single document.
    #   dir=/path/to/directory  index a different directory
    #   clear=true              delete every document in the core first
    # e.g. bundle exec rails dlc:index:fixtures dir=../ldpd-dcv/tmp/fixtures clear=true
    # Runs only in the development and test environments, so it can never replace the data of a
    # deployed environment (dlc_dev, dlc_test, dlc_staging, dlc_prod, ...).
    desc 'Index a directory of JSON Solr documents (default: spec/fixtures/solr_docs)'
    task fixtures: :environment do
      unless Rails.env.local?
        abort 'dlc:index:fixtures loads fixture data, so it only runs in the development and test environments, ' \
              "not in #{Rails.env}."
      end

      dir = ENV.fetch('dir', Rails.root.join('spec/fixtures/solr_docs').to_s)
      clear = ENV['clear'] == 'true'
      loader = Dlc::Solr::FixtureLoader.new(dir)
      abort "No .json files found in #{dir}" if loader.files.empty?

      puts "Indexing #{loader.files.length} file(s) from #{dir} into #{Dlc::Solr.url}"
      puts 'Deleting every document in the core first (clear=true)' if clear
      result = loader.run(clear: clear)

      puts "Indexed #{result.docs_indexed} document(s) from #{result.files_loaded} file(s). " \
           "The core now has #{Dlc::Solr.count} document(s)."
      if result.failures.any?
        abort "#{result.failures.length} file(s) could not be indexed:\n  #{result.failures.join("\n  ")}"
      end
    rescue RSolr::Error::ConnectionRefused
      abort "Could not connect to Solr at #{Dlc::Solr.url}. Is it running? (npm run docker-development-up)"
    end
  end
end
