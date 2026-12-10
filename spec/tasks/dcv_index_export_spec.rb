require 'rails_helper'
require 'rake'

describe 'dcv:index:export' do
	let(:task) { Rake::Task['dcv:index:export'] }
	let(:output_dir) { File.join(Dir.mktmpdir, 'fixtures') }
	let(:env) { { 'pid' => 'cul:item1,cul:asset1', 'output_dir' => output_dir } }
	let(:site_uri) { 'info:fedora/cul:site1' }
	# publisher_ssim for each exported pid; the site itself is published to the "sites" publish target
	let(:publishers) do
		{
			'cul:item1' => [site_uri], 'cul:asset1' => [site_uri], 'cul:asset2' => [site_uri],
			'cul:site1' => ['info:fedora/cul:sites'], 'cul:sites' => []
		}
	end
	let(:members) { { 'cul:item1' => ['cul:asset1', 'cul:asset2'] } }
	# access_control_levels_ssim for each pid; none means public, as in Ability
	let(:access_levels) { {} }
	let(:exported_pids) { [] } # pids written to output_dir, in order

	before(:all) { Rails.application.load_tasks unless Rake::Task.task_defined?('dcv:index:export') }

	before do
		task.reenable
		allow(Dcv::Solr::FedoraIndexer).to receive(:export_documents) do |pid|
			[{ id: pid, 'publisher_ssim' => publishers.fetch(pid, []), 'access_control_levels_ssim' => access_levels.fetch(pid, []) }]
		end
		allow(Dcv::Solr::FedoraIndexer).to receive(:write_export).and_wrap_original do |original, pid, docs, dir|
			exported_pids << pid
			original.call(pid, docs, dir)
		end
		allow(Cul::Hydra::RisearchMembers).to receive(:get_direct_member_pids) { |pid| members.fetch(pid, []) }
		stub_const('ENV', ENV.to_h.merge(env))
	end

	after { FileUtils.remove_entry(File.dirname(output_dir)) }

	it 'requires output_dir' do
		stub_const('ENV', ENV.to_h.except('output_dir'))
		expect { task.invoke }.to raise_error(/output_dir is required/)
	end

	it 'by default exports each pid, its direct members and their publish targets, once each' do
		expect { task.invoke }.to output(/Exported 4 pid\(s\)/).to_stdout
		expect(exported_pids).to eql(['cul:item1', 'cul:site1', 'cul:asset1', 'cul:asset2'])
		expect(Dir.children(output_dir).sort).to eql(['cul_asset1.json', 'cul_asset2.json', 'cul_item1.json', 'cul_site1.json'])
	end

	context 'with members that are not public and published' do
		let(:env) { { 'pid' => 'cul:item1', 'output_dir' => output_dir } }
		let(:members) { { 'cul:item1' => ['cul:asset1', 'cul:closed', 'cul:unpublished', 'cul:onsite'] } }
		let(:access_levels) { { 'cul:asset1' => ['Public Access'], 'cul:closed' => ['Closed'], 'cul:onsite' => ['On-site Access'] } }
		let(:publishers) { { 'cul:item1' => [site_uri], 'cul:asset1' => [site_uri], 'cul:closed' => [site_uri], 'cul:onsite' => [site_uri] } }
		it 'skips them and lists them at the end' do
			expect { task.invoke }.to output(/Skipped 3 member\(s\) that are not public and published: cul:closed, cul:unpublished, cul:onsite/).to_stdout
			expect(exported_pids).to eql(['cul:item1', 'cul:site1', 'cul:asset1'])
		end
	end

	context 'with a listed pid that is not public' do
		let(:env) { { 'pid' => 'cul:item1', 'output_dir' => output_dir, 'include_members' => 'false' } }
		let(:access_levels) { { 'cul:item1' => ['Closed'] } }
		it 'exports it, since it was asked for by name' do
			expect { task.invoke }.to output.to_stdout
			expect(exported_pids).to include('cul:item1')
		end
	end

	it "does not export a publish target's own publish targets" do
		expect { task.invoke }.to output.to_stdout
		expect(exported_pids).not_to include('cul:sites')
	end

	it 'does not look up members of publish targets' do
		expect { task.invoke }.to output.to_stdout
		expect(Cul::Hydra::RisearchMembers).to have_received(:get_direct_member_pids).with('cul:item1')
		expect(Cul::Hydra::RisearchMembers).to have_received(:get_direct_member_pids).with('cul:asset1')
		expect(Cul::Hydra::RisearchMembers).not_to have_received(:get_direct_member_pids).with('cul:site1')
		expect(Cul::Hydra::RisearchMembers).not_to have_received(:get_direct_member_pids).with('cul:sites')
	end

	context 'with include_members=false' do
		let(:env) { { 'pid' => 'cul:item1', 'output_dir' => output_dir, 'include_members' => 'false' } }
		it 'does not export members' do
			expect { task.invoke }.to output(/Exported 2 pid\(s\)/).to_stdout
			expect(Cul::Hydra::RisearchMembers).not_to have_received(:get_direct_member_pids)
			expect(exported_pids).to eql(['cul:item1', 'cul:site1'])
		end
	end

	context 'with include_publishers=false' do
		let(:env) { { 'pid' => 'cul:item1', 'output_dir' => output_dir, 'include_publishers' => 'false' } }
		it 'does not export publish targets' do
			expect { task.invoke }.to output(/Exported 3 pid\(s\)/).to_stdout
			expect(exported_pids).to eql(['cul:item1', 'cul:asset1', 'cul:asset2'])
		end
	end

	it 'reports members that could not be exported and keeps going' do
		allow(Dcv::Solr::FedoraIndexer).to receive(:export_documents).with('cul:asset2').and_return(nil)
		expect { task.invoke }.to output(/1 pid\(s\) could not be exported: cul:asset2/).to_stdout
	end

	it 'reports a failed member lookup and keeps going' do
		allow(Cul::Hydra::RisearchMembers).to receive(:get_direct_member_pids).with('cul:item1').and_raise(RestClient::RequestTimeout)
		expect { task.invoke }.to output(/Exported cul:asset1.*could not be exported: cul:item1 \(members\)/m).to_stdout
	end
end
