require 'spec_helper'

describe 'docker::exec', :type => :define do
  let(:title) { 'sample' }
	let(:facts) { {
    :os => {
        :architecture => "amd64",
        :distro => {
          :codename => "jessie",
          :id => "Debian",
          :release => {
            :full => "8.0",
            :major => "8"
          }
        },
        :family => "Debian",
        :hardware => "x86_64",
        :name => "Debian",
        :release => {
          :full => "8.0",
          :major => "8"
        },
      },
		:kernelrelease             => '3.2.0-4-amd64',
	} }

  context 'when running detached' do
      let(:params) { {'command' => 'command', 'container' => 'container', 'detach' => true} }
      it { should contain_exec('docker exec --detach=true container command') }
  end

  context 'when running with tty' do
      let(:params) { {'command' => 'command', 'container' => 'container', 'tty' => true} }
      it { should contain_exec('docker exec --tty=true container command') }
  end

  context 'when running with interactive' do
      let(:params) { {'command' => 'command', 'container' => 'container', 'interactive' => true} }
      it { should contain_exec('docker exec --interactive=true container command') }
  end
end
