# frozen_string_literal: true

require 'spec_helper'
require 'puppet_metadata/command/puppet_versions'

describe PuppetVersionsCommand do
  subject(:command) { described_class.new([], options) }

  include_context 'with mock eol dates'

  let(:options) { {} }

  describe '#run' do
    it 'shows a header' do
      expect { command.run }.to output(/\AOS +Release +Puppet AIO +OpenVox AIO +Distro Puppet +EOL\n/).to_stdout
    end

    it 'shows the AIO builds' do
      expect { command.run }.to output(/^Debian +12 +7, 8 +7, 8, 9 +2028-06-30$/).to_stdout
    end

    it 'shows which OSes use the builds of another OS' do
      expect { command.run }.to output(/^AlmaLinux, CentOS, OracleLinux, Rocky, Scientific use the RedHat AIO builds\.$/).to_stdout
    end

    context 'with --os' do
      let(:options) { { os: 'Debian' } }

      it 'only shows the specified OS' do
        expect { command.run }.to output(<<~OUTPUT).to_stdout
          OS      Release  Puppet AIO  OpenVox AIO  Distro Puppet  EOL
          Debian  11       7, 8        7, 8                        2026-08-31
          Debian  12       7, 8        7, 8, 9                     2028-06-30
          Debian  13                   8, 9                        2030-06-30
        OUTPUT
      end
    end

    context 'with --os for an OS using the builds of another OS' do
      let(:options) { { os: 'Rocky' } }

      it 'shows its own releases with the builds of the other OS' do
        expect { command.run }.to output(/^Rocky +8 +7, 8 +7, 8, 9 /).to_stdout
      end

      it 'does not show releases it does not have' do
        expect { command.run }.not_to output(/^Rocky +7 /).to_stdout
      end
    end

    context 'with --os for a distro Puppet' do
      let(:options) { { os: 'Fedora' } }
      let(:mock_eol_dates) { super().merge('Fedora' => { '39' => '2024-11-26' }) }

      it 'shows the distro Puppet version' do
        expect { command.run }.to output(/^Fedora +39 +8 +2024-11-26$/).to_stdout
      end
    end

    context 'with --os for an unknown OS' do
      let(:options) { { os: 'DoesNotExist' } }

      it 'exits with an error' do
        expect { command.run }.to raise_error(SystemExit).and output(/No Puppet versions known for DoesNotExist/).to_stderr
      end
    end
  end
end
