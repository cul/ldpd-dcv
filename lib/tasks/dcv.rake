module Dlc
  module Pids
    def self.each(pid=nil,list=nil)
      pid = pid ? pid.split(',') : []
      total = pid.count
      open(list) {|b| total += b.count } if list
      counter = 0
      pid.each do |val|
        counter += 1
        yield val, counter, total
      end
      if list
        open(list) do |b|
          b.each do |val|
            val.strip!
            counter += 1
            yield val, counter, total
          end
        end
      end
    end
  end
  module Index
    def self.log_level=(level)

      # Update (2016-02-22): (connection.api.send :logger) returns nil, but we aren't
      # seeing debug level ActiveFedora logging anymore, so we should be okay without this.

      ## -- Don't do debug-level ActiveFedora logging --
      ## initialize the fedora connection if necessary
      #connection = (ActiveFedora::Base.fedora_connection[0] ||= ActiveFedora::RubydoraConnection.new(ActiveFedora.config.credentials)).connection
      ## the logger accessor is private
      #(connection.api.send :logger).level = level

      Rails.logger.level = level
    end
  end
end
namespace :dcv do

  namespace :rails_cache do
    task :clear => :environment do
      Rails.cache.clear
    end
  end

  namespace :index do
    task :list => :environment do
      Dlc::Index.log_level = Logger::INFO

      softcommit = (ENV['softcommit'] == 'false' ? false : true)
      start_at   = ENV['start_at'].to_s.strip
      started    = start_at.empty? # If start_at was given, process everything.

      start_time = Time.now
      Dlc::Pids.each(ENV['pid'], ENV['list']) do |pid, current, len|
        unless started
          if pid.to_s.strip == start_at
            started = true
            puts "Starting at #{pid} (#{current} of #{len})"
          else
            next
          end
        end

        Dcv::Solr::FedoraIndexer.index_pid(pid, false, false, softcommit)
        puts "Processed #{pid} | #{current} of #{len} | #{Time.now - start_time} seconds"
        sleep(2) if current % 1000 == 0
      end

      puts "WARNING: start_at pid #{start_at} was never found. Nothing was indexed." unless started
    end

    # Write solr JSON for each pid to output_dir/<pid with non-alphanumerics as underscores>.json
    # instead of indexing it. Each file holds an array: the object's doc, then any proxy docs.
    # By default this also exports, once each:
    #   - each listed pid's direct members in the Fedora resource index (one level, not recursive);
    #     turn off with include_members=false. A member is skipped unless it is published to a site
    #     and is public (or has no access level), because Fedora also returns closed and unpublished
    #     members that prod does not index.
    #   - the publish targets (sites) in publisher_ssim of each listed pid and member, but not the
    #     publish targets' own publishers or members; turn off with include_publishers=false
    # e.g. bundle exec rake dcv:index:export list=tmp/fixture_pids.txt output_dir=tmp/fixtures
    task :export => :environment do
      Dlc::Index.log_level = Logger::INFO

      output_dir = ENV['output_dir'].to_s.strip
      raise "output_dir is required (e.g. output_dir=/path/to/some/directory)" if output_dir.empty?
      FileUtils.mkdir_p(output_dir)

      start_at           = ENV['start_at'].to_s.strip
      started            = start_at.empty? # If start_at was given, process everything.
      include_members    = (ENV['include_members'] != 'false')
      include_publishers = (ENV['include_publishers'] != 'false')
      failed             = []
      skipped            = [] # members that are not public and published
      exported           = Set.new # each pid is exported at most once, however many ways it is reached
      start_time         = Time.now

      # Export pid unless it has already been exported, then (if include_publishers and follow_publishers)
      # its publish targets. Publish targets are exported with follow_publishers false, so the
      # publish targets they are themselves published to (which prod may not index) are left out.
      # @param description [String] how this pid was reached, for progress output
      # @param public_only [Boolean] skip the pid unless it is public and published to a site
      # @return [Boolean] false if the export failed
      export = lambda do |pid, description, indent: '', follow_publishers: true, public_only: false|
        return true if exported.include?(pid) || skipped.include?(pid)
        solr_docs = Dcv::Solr::FedoraIndexer.export_documents(pid)
        unless solr_docs
          failed << pid
          return false
        end
        if public_only && !Dcv::Solr::FedoraIndexer.public_and_published?(solr_docs.first)
          skipped << pid
          puts "#{indent}Skipped #{pid} because it is not public and published to a site | #{description}"
          return true
        end
        path = Dcv::Solr::FedoraIndexer.write_export(pid, solr_docs, output_dir)
        exported << pid
        puts "#{indent}Exported #{pid} to #{path} | #{description} | #{Time.now - start_time} seconds"
        if include_publishers && follow_publishers
          main_doc = solr_docs.first
          publisher_uris = Array(main_doc['publisher_ssim'])
          publisher_uris.map { |uri| uri.to_s.sub('info:fedora/', '') }.each do |publisher_pid|
            export.call(publisher_pid, "publisher of #{pid}", indent: '  ', follow_publishers: false)
          end
        end
        true
      end

      Dlc::Pids.each(ENV['pid'], ENV['list']) do |pid, current, len|
        unless started
          if pid.to_s.strip == start_at
            started = true
            puts "Starting at #{pid} (#{current} of #{len})"
          else
            next
          end
        end

        next unless export.call(pid, "#{current} of #{len}")

        next unless include_members
        begin
          member_pids = Cul::Hydra::RisearchMembers.get_direct_member_pids(pid)
        rescue SystemExit, Interrupt
          raise
        rescue Exception => e
          puts "Encountered problem looking up members of #{pid}.  Skipping its members.  Exception class: #{e.class.name}.  Message: #{e.message}"
          failed << "#{pid} (members)"
          next
        end
        member_pids.each.with_index(1) do |member_pid, member_current|
          export.call(member_pid, "member #{member_current} of #{member_pids.length} of #{pid}", indent: '  ', public_only: true)
        end
      end

      puts "WARNING: start_at pid #{start_at} was never found. Nothing was exported." unless started
      puts "Exported #{exported.length} pid(s) to #{output_dir}"
      puts "Skipped #{skipped.length} member(s) that are not public and published: #{skipped.join(', ')}" if skipped.any?
      puts "WARNING: #{failed.length} pid(s) could not be exported: #{failed.join(', ')}" if failed.any?
    end

    task :queue => :environment do
      Dlc::Index.log_level = Logger::INFO

      softcommit = (ENV['softcommit'] == 'true')
      start_at   = ENV['start_at'].to_s.strip
      started    = start_at.empty? # If start_at was given, process everything.

      Dlc::Pids.each(ENV['pid'],ENV['list']) do |pid, current, len|
        unless started
          if pid.to_s.strip == start_at
            started = true
            puts "Starting at #{pid} (#{current} of #{len})"
          else
            next
          end
        end

        # Queue for reindex
        # Since we only have one solr index right now, all index requests to go the main core and the 'subsite_keys' value does nothing
        Dcv::Queue.index_object({'pid' => pid, 'subsite_keys' => ['catalog'], 'softcommit' => softcommit})
        puts "Queued #{current} of #{len} (#{pid})"
      end
    end
  end

  namespace :util do
    task :add_dcv_publish_target => :environment do

      dcv_publish_target = ENV.fetch('target','info:fedora/cul:vmcvdnck2d')
      uri_patt = /^info\:fedora\/.+/
      dcv_publish_target = "info:fedora/#{dcv_publish_target}" unless dcv_publish_target =~ uri_patt
      raise "Bad target: \"#{ENV['target']}\"" unless dcv_publish_target =~ uri_patt
      Dlc::Index.log_level = Logger::INFO
      start_time = Time.now
      Dlc::Pids.each(ENV['pid'],ENV['list']) do |pid,counter,total|
        begin
          obj = ActiveFedora::Base.find(pid)
          # Preserve other publishers, if present.  Add new publisher if it's not already present.
          current_publishers = obj.relationships(:publisher)
          next if current_publishers.include?(dcv_publish_target)
          current_publishers << dcv_publish_target

          obj.clear_relationship(:publisher)
          current_publishers.each { |publisher| obj.add_relationship(:publisher, publisher)}

          obj.save({update_index: false})
        rescue SystemExit, Interrupt => e
          # Allow system interrupt (ctrl+c)
          raise e
        rescue Exception => e
          Rails.logger.error "Encountered problem with #{pid}.  Skipping record.  Exception: #{e.message}"
        end

        puts "Added DLC publish target to #{pid} | #{counter} of #{total} | #{Time.now - start_time} seconds"
      end
    end
  end

end
