# frozen_string_literal: true

require 'rails_helper'
require 'rake'

Rails.application.load_tasks unless Rake::Task.task_defined?('dlc:index:fixtures')

RSpec.describe 'dlc:index:fixtures' do # rubocop:disable RSpec/DescribeClass
  let(:task) { Rake::Task['dlc:index:fixtures'] }
  let(:dir) { Dir.mktmpdir('dlc_index_fixtures_spec') }
  let(:env) { { 'dir' => dir } }

  before do
    File.write(File.join(dir, 'cul_item1.json'), JSON.generate([{ 'id' => 'cul:item1' }, { 'id' => 'proxy1' }]))
    File.write(File.join(dir, 'cul_asset1.json'), JSON.generate([{ 'id' => 'cul:asset1' }]))
    allow(Dlc::Solr).to receive_messages(add: nil, commit: nil, delete_all: nil, count: 3)
  end

  # A task runs once per process unless re-enabled.
  after do
    task.reenable
    FileUtils.remove_entry(dir)
  end

  # Run the task with only the dir/clear options in env set. stub_const swaps ENV for a plain Hash
  # for this example alone, so nothing needs restoring afterwards.
  def run_task
    stub_const('ENV', ENV.to_h.except('dir', 'clear').merge(env))
    task.invoke
  end

  # The task aborts (exit status 1) with a message; capture it rather than printing it
  def run_task_expecting_abort(message)
    expect { expect { run_task }.to raise_error(SystemExit, message) }.to output.to_stderr
  end

  it 'indexes every file in dir and commits' do
    expect { run_task }.to output.to_stdout
    expect(Dlc::Solr).to have_received(:add).twice
    expect(Dlc::Solr).to have_received(:commit)
  end

  it 'does not perform any deletion operations on solr core documents' do
    expect { run_task }.to output.to_stdout
    expect(Dlc::Solr).not_to have_received(:delete_all)
  end

  it 'prints where it is indexing to and a summary' do
    expect { run_task }.to output(
      a_string_including("Indexing 2 file(s) from #{dir} into #{Dlc::Solr.url}",
                         'Indexed 3 document(s) from 2 file(s). The core now has 3 document(s).')
    ).to_stdout
  end

  context 'with clear=true' do
    let(:env) { { 'dir' => dir, 'clear' => 'true' } }

    it 'empties the core first' do
      expect { run_task }.to output(/Deleting every document in the core first/).to_stdout
      expect(Dlc::Solr).to have_received(:delete_all)
    end
  end

  context 'with clear set to anything but true' do
    let(:env) { { 'dir' => dir, 'clear' => 'yes' } }

    it 'does not perform any deletion operations on solr core documents' do
      expect { run_task }.to output.to_stdout
      expect(Dlc::Solr).not_to have_received(:delete_all)
    end
  end

  context 'without dir' do
    let(:env) { {} }

    it 'reads spec/fixtures/solr_docs' do
      default_dir = Rails.root.join('spec/fixtures/solr_docs').to_s
      # Stands in for the default directory, so that the result does not depend on what is committed there
      loader = instance_double(Dlc::Solr::FixtureLoader, files: [])
      allow(Dlc::Solr::FixtureLoader).to receive(:new).and_return(loader)
      run_task_expecting_abort("No .json files found in #{default_dir}")
      expect(Dlc::Solr::FixtureLoader).to have_received(:new).with(default_dir)
    end
  end

  context 'when dir has no .json files' do
    let(:env) { { 'dir' => Dir.mktmpdir('empty', dir) } }

    it 'aborts without touching Solr' do
      run_task_expecting_abort(/No \.json files found in /)
      expect(Dlc::Solr).not_to have_received(:commit)
    end
  end

  context 'when a file cannot be indexed' do
    before { File.write(File.join(dir, 'cul_broken.json'), '{"id": ') }

    it 'indexes the other files, then exits with an error naming the file' do
      expect { run_task_expecting_abort(/1 file\(s\) could not be indexed:\n  cul_broken\.json: /) }
        .to output(/Indexed 3 document\(s\) from 2 file\(s\)/).to_stdout
      expect(Dlc::Solr).to have_received(:add).twice
    end
  end

  context 'when Solr is not running' do
    before do
      allow(Dlc::Solr).to receive(:add)
        .and_raise(RSolr::Error::ConnectionRefused.new({ uri: URI(Dlc::Solr.url) }))
    end

    it 'exits with an error saying so' do
      expect { run_task_expecting_abort(/Could not connect to Solr at #{Regexp.escape(Dlc::Solr.url)}/) }
        .to output.to_stdout
    end
  end

  context 'in the development environment' do
    before { allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new('development')) }

    it 'runs' do
      expect { run_task }.to output.to_stdout
      expect(Dlc::Solr).to have_received(:add).twice
    end
  end

  # Deployed environments (see config/deploy/*.rb), and production in case one is ever added
  %w[dlc_dev dlc_dev_new dlc_test dlc_staging dlc_prod production].each do |environment|
    context "in the #{environment} environment" do
      before { allow(Rails).to receive(:env).and_return(ActiveSupport::EnvironmentInquirer.new(environment)) }

      let(:env) { { 'dir' => dir, 'clear' => 'true' } }

      it 'refuses to run, without touching Solr' do
        run_task_expecting_abort('dlc:index:fixtures loads fixture data, so it only runs in the development and ' \
                                 "test environments, not in #{environment}.")
        expect(Dlc::Solr).not_to have_received(:delete_all)
        expect(Dlc::Solr).not_to have_received(:add)
      end
    end
  end
end
