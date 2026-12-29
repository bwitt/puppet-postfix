# frozen_string_literal: true

require 'spec_helper_acceptance'

describe 'postfix main.cf' do
  def stop_default_mailer
    <<-EOS
      # Make sure the default mailer is stopped in docker containers
      if fact('os.name') == 'Debian' {
        service { 'exim4':
          ensure    => stopped,
          hasstatus => false,
          before    => Class['postfix'],
        }
      }
      if fact('os.family') == 'RedHat' {
        service { 'sendmail':
          ensure    => stopped,
          hasstatus => false,
          before    => Class['postfix'],
        }
      }
    EOS
  end

  def apply_postfix(params = '')
    pp = <<-EOS
      #{stop_default_mailer}
      class { 'postfix':
        mta            => true,
        relayhost      => 'direct',
        smtp_listen    => 'all',
        inet_protocols => 'ipv4',
        #{params}
      }
    EOS
    apply_manifest(pp, catch_failures: true)
    apply_manifest(pp, catch_changes: true)
  end

  def master_pid
    shell('cat "$(postconf -h queue_directory)/pid/master.pid"').stdout.strip
  end

  context 'when main.cf has settings Puppet does not declare' do
    it 'removes them' do
      apply_manifest("package { 'postfix': ensure => installed }", catch_failures: true)
      shell("touch /etc/postfix/main.cf && postconf -e 'delay_warning_time = 4h'")

      apply_postfix
    end

    describe file('/etc/postfix/main.cf') do
      its(:content) { is_expected.to match %r{\A# file managed by puppet$} }
      its(:content) { is_expected.to match %r{^relayhost =$} }
      its(:content) { is_expected.to match %r{^compatibility_level = } }
      its(:content) { is_expected.not_to match %r{delay_warning_time} }
    end

    # newaliases fails when alias_database falls back to an unsupported map type
    describe command('postfix check && newaliases') do
      its(:exit_status) { is_expected.to eq 0 }
    end

    describe service('postfix') do
      it { is_expected.to be_running }
    end
  end

  # concat fragments send no refresh events: inet changes must still restart postfix
  context 'when inet_interfaces changes' do
    it('restarts postfix') do
      apply_postfix("inet_interfaces => '127.0.0.1',")
      apply_postfix("inet_interfaces => 'all',")
    end

    describe port(25) do
      it { is_expected.to be_listening.on('0.0.0.0').with('tcp') }
    end
  end

  context 'when only myorigin changes' do
    it 'does not restart postfix' do
      apply_postfix("inet_interfaces => 'all', myorigin => 'before.example.com',")
      pid_before = master_pid

      apply_postfix("inet_interfaces => 'all', myorigin => 'after.example.com',")

      expect(master_pid).to eq(pid_before)
      expect(shell('postconf -h myorigin').stdout.strip).to eq('after.example.com')
    end
  end
end
