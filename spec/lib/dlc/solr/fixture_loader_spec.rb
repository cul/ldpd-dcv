# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Dlc::Solr::FixtureLoader do
  subject(:loader) { described_class.new(dir, solr: solr, out: out) }

  let(:dir) { Dir.mktmpdir('fixture_loader_spec') }
  let(:solr) { class_double(Dlc::Solr, add: nil, commit: nil, delete_all: nil) }
  let(:out) { StringIO.new }

  # An item document followed by its structMetadata proxy, as written by the old app's dcv:index:export
  let(:item_docs) do
    [
      { 'id' => 'cul:item1', 'title_ssm' => ['An item'], 'search_scope_ssi' => nil },
      { 'id' => 'info:fedora/cul:item1/structMetadata/1', 'proxyIn_ssi' => 'info:fedora/cul:item1',
        'proxyFor_ssi' => 'cul:asset1' }
    ]
  end
  let(:asset_doc) { { 'id' => 'cul:asset1', 'dc_type_ssm' => ['StillImage'] } }

  after { FileUtils.remove_entry(dir) }

  def write_file(dest_dir, name, content)
    path = File.join(dest_dir, name)
    File.write(path, content.is_a?(String) ? content : JSON.generate(content))
    path
  end

  # An RSolr::Error::Http like the one RSolr raises when Solr rejects an update
  def solr_rejection(body)
    RSolr::Error::Http.new({ uri: URI('http://localhost:9983/solr/dlc/update') },
                           { status: 400, body: body.dup, headers: { 'content-type' => 'application/json' } })
  end

  describe '#files' do
    it 'lists the .json files in the directory, sorted' do
      write_file(dir, 'cul_b.json', [asset_doc])
      write_file(dir, 'cul_a.json', [asset_doc])
      write_file(dir, 'README.md', 'not a fixture')
      write_file(dir, '.keep', '')
      expect(loader.files.map { |path| File.basename(path) }).to eq(%w[cul_a.json cul_b.json])
    end

    it 'is empty for a directory with no .json files' do
      expect(loader.files).to be_empty
    end
  end

  describe '#documents_from' do
    it 'returns every document in an array file' do
      path = write_file(dir, 'cul_item1.json', item_docs)
      expect(loader.documents_from(path).pluck('id')).to eq(['cul:item1', 'info:fedora/cul:item1/structMetadata/1'])
    end

    it 'accepts a file holding a single document' do
      path = write_file(dir, 'cul_asset1.json', asset_doc)
      expect(loader.documents_from(path)).to eq([asset_doc])
    end

    it 'drops fields whose value is null' do
      path = write_file(dir, 'cul_item1.json', item_docs)
      expect(loader.documents_from(path).first).to eq('id' => 'cul:item1', 'title_ssm' => ['An item'])
    end

    it 'raises JSON::ParserError for invalid JSON' do
      path = write_file(dir, 'broken.json', '[{"id": "cul:1",')
      expect { loader.documents_from(path) }.to raise_error(JSON::ParserError)
    end

    it 'raises ArgumentError for an empty array' do
      path = write_file(dir, 'empty.json', [])
      expect { loader.documents_from(path) }.to raise_error(ArgumentError, /non-empty array/)
    end

    it 'raises ArgumentError for JSON that is not documents' do
      path = write_file(dir, 'strings.json', %w[a b])
      expect { loader.documents_from(path) }.to raise_error(ArgumentError, /JSON object/)
    end

    it 'raises ArgumentError when a document has no id' do
      path = write_file(dir, 'no_id.json', [asset_doc, { 'title_ssm' => ['No id'] }])
      expect { loader.documents_from(path) }.to raise_error(ArgumentError, 'every document needs an id')
    end
  end

  describe '#run' do
    before do
      write_file(dir, 'cul_asset1.json', [asset_doc])
      write_file(dir, 'cul_item1.json', item_docs)
    end

    it 'sends each file to Solr in one request, then commits once' do
      loader.run
      expect(solr).to have_received(:add).with([asset_doc]).ordered
      expect(solr).to have_received(:add).with(item_docs.map(&:compact)).ordered
      expect(solr).to have_received(:commit).once.ordered
    end

    it 'returns the number of files and documents indexed' do
      result = loader.run
      expect(result).to have_attributes(files_loaded: 2, docs_indexed: 3, failures: [])
    end

    it 'reports each file it indexes' do
      loader.run
      expect(out.string.lines).to eq(["Indexed 1 document(s) from cul_asset1.json\n",
                                      "Indexed 2 document(s) from cul_item1.json\n"])
    end

    it 'keeps what is already in the core by default' do
      loader.run
      expect(solr).not_to have_received(:delete_all)
    end

    it 'empties the core before indexing when clear is true' do
      loader.run(clear: true)
      expect(solr).to have_received(:delete_all).ordered
      expect(solr).to have_received(:add).twice.ordered
    end

    it 'commits even when the directory has no .json files' do
      empty_loader = described_class.new(Dir.mktmpdir('empty', dir), solr: solr, out: out)
      expect(empty_loader.run).to have_attributes(files_loaded: 0, docs_indexed: 0, failures: [])
      expect(solr).to have_received(:commit)
    end

    context 'when a file cannot be read' do
      before { write_file(dir, 'cul_broken.json', '{"id": ') }

      it 'skips that file and indexes the others' do
        expect(loader.run.files_loaded).to eq(2)
        expect(solr).to have_received(:add).twice
      end

      it 'reports the file by name' do
        expect(loader.run.failures).to contain_exactly(a_string_starting_with('cul_broken.json: '))
        expect(out.string).to include('Skipped cul_broken.json: ')
      end
    end

    context 'when a file is not a list of documents' do
      before { write_file(dir, 'cul_no_id.json', [{ 'title_ssm' => ['No id'] }]) }

      it 'reports why' do
        expect(loader.run.failures).to eq(['cul_no_id.json: every document needs an id'])
      end
    end

    context 'when Solr rejects a file' do
      before do
        body = '{"error":{"msg":"ERROR: [doc=cul:asset1] unknown field \'bogus\'","code":400}}'
        allow(solr).to receive(:add).with([asset_doc]).and_raise(solr_rejection(body))
      end

      it "reports Solr's reason and goes on with the other files" do
        result = loader.run
        expect(result.failures).to eq(["cul_asset1.json: ERROR: [doc=cul:asset1] unknown field 'bogus'"])
        expect(result).to have_attributes(files_loaded: 1, docs_indexed: 2)
        expect(solr).to have_received(:commit)
      end

      it "falls back to the error's first line when Solr's response is not JSON" do
        allow(solr).to receive(:add).with([asset_doc]).and_raise(solr_rejection('<html>Bad Request</html>'))
        expect(loader.run.failures).to eq(['cul_asset1.json: RSolr::Error::Http - 400 Bad Request'])
      end
    end

    context 'when Solr is not running' do
      before do
        allow(solr).to receive(:add)
          .and_raise(RSolr::Error::ConnectionRefused.new({ uri: URI('http://localhost:9983/solr/dlc/update') }))
      end

      it 'stops at the first file instead of reporting every file as skipped' do
        expect { loader.run }.to raise_error(RSolr::Error::ConnectionRefused)
        expect(solr).to have_received(:add).once
        expect(solr).not_to have_received(:commit)
      end
    end
  end
end
