require 'rails_helper'

describe Dcv::Solr::FedoraIndexer, type: :unit do
	describe '#extract_index_opts' do
		context 'with empty arguments' do
			let(:args) { [] }
			let(:extracted_opts) { described_class.extract_index_opts(args) }
			it 'returns defaults' do
				expect(extracted_opts).to eq(described_class::DEFAULT_INDEX_OPTS)
			end
		end
		context 'with legacy positional arguments' do
			let(:args) { [:skip_generic_resources, :verbose_output, :softcommit] }
			let(:extracted_opts) { described_class.extract_index_opts(args) }
			it 'retains legacy positional arguments' do
				expected_opts = args.map {|arg| [arg, arg] }.to_h.merge(reraise: false)
				expect(extracted_opts).to  eq(expected_opts)
			end
		end
		context 'with an opts hash' do
			let(:args) { [{ reraise: true }] }
			let(:extracted_opts) { described_class.extract_index_opts(args) }
			it 'extracts merges into defaults' do
				expect(extracted_opts).to eq(described_class::DEFAULT_INDEX_OPTS.merge(args.first))
			end
		end
	end
	describe '#index_pid' do
		let(:index_opts) { { skip_generic_resources: false, softcommit: true, reraise: true } }
		let(:mock_object) { ActiveFedora::Base.new }
		let(:pid) { 'abc:123' }
		before do
			mock_object.add_relationship(:has_model, 'info:fedora/ldpd:GenericResource')
			expect(ActiveFedora::Base).to receive(:find).with(pid, any_args).and_return(mock_object)
		end
		it "looks up an object and calls update_index" do
			expect(ActiveFedora::SolrService).to receive(:add)
			described_class.index_pid(pid, index_opts)
		end
		context 'skipping generic resources' do
			let(:index_opts) { { skip_generic_resources: true, softcommit: true, reraise: true } }
			it "does not index a generic resource" do
				expect(ActiveFedora::SolrService).not_to receive(:add)
				described_class.index_pid(pid, index_opts)
			end
		end
	end
	describe '#export_filename' do
		it "replaces non-alphanumeric characters with underscores" do
			expect(described_class.export_filename('abc:123')).to eql('abc_123.json')
			expect(described_class.export_filename('cul:a.b-c')).to eql('cul_a_b_c.json')
		end
	end
	describe '#export_pid' do
		let(:pid) { 'abc:123' }
		let(:output_dir) { Dir.mktmpdir }
		let(:solr_docs) { [{ 'id' => pid }, { 'id' => 'proxy', 'proxyIn_ssi' => "info:fedora/#{pid}" }] }
		let(:adapter) { instance_double(Dcv::Solr::DocumentAdapter::ActiveFedora, solr_documents: solr_docs) }
		after { FileUtils.remove_entry(output_dir) }
		it "writes the solr documents as a JSON array without indexing them" do
			expect(ActiveFedora::Base).to receive(:find).with(pid, any_args).and_return(ActiveFedora::Base.new)
			expect(Dcv::Solr::DocumentAdapter).to receive(:ActiveFedora).and_return(adapter)
			expect(ActiveFedora::SolrService).not_to receive(:add)
			expect(described_class.export_pid(pid, output_dir)).to eql(solr_docs)
			expect(JSON.parse(File.read(File.join(output_dir, 'abc_123.json')))).to eql(solr_docs)
		end
		it "returns nil and writes nothing when the object cannot be loaded" do
			expect(ActiveFedora::Base).to receive(:find).and_raise(ActiveFedora::ObjectNotFoundError)
			expect(described_class.export_pid(pid, output_dir)).to be_nil
			expect(Dir.children(output_dir)).to be_empty
		end
		it "raises when reraise is set" do
			expect(ActiveFedora::Base).to receive(:find).and_raise(ActiveFedora::ObjectNotFoundError)
			expect { described_class.export_pid(pid, output_dir, reraise: true) }.to raise_error(ActiveFedora::ObjectNotFoundError)
		end
	end
	describe '#public_and_published?' do
		let(:publisher) { ['info:fedora/cul:site1'] }
		it 'is true for a published doc with public or no access levels' do
			expect(described_class.public_and_published?({ publisher_ssim: publisher, access_control_levels_ssim: ['Public Access'] })).to be true
			expect(described_class.public_and_published?({ 'publisher_ssim' => publisher })).to be true
			expect(described_class.public_and_published?({ publisher_ssim: publisher, access_control_levels_ssim: [] })).to be true
		end
		it 'is false for an unpublished doc' do
			expect(described_class.public_and_published?({ access_control_levels_ssim: ['Public Access'] })).to be false
			expect(described_class.public_and_published?({ publisher_ssim: [] })).to be false
		end
		it 'is false when any access level is not public' do
			['Closed', 'On-site Access', 'Embargoed', 'Specified Group/UNI Access'].each do |level|
				expect(described_class.public_and_published?({ publisher_ssim: publisher, access_control_levels_ssim: [level] })).to be false
				expect(described_class.public_and_published?({ publisher_ssim: publisher, access_control_levels_ssim: ['Public Access', level] })).to be false
			end
		end
	end
end
