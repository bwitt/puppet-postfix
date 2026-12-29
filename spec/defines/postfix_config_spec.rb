# frozen_string_literal: true

require 'spec_helper'

describe 'postfix::config' do
  let(:title) { 'foo' }

  let :pre_condition do
    "class { 'postfix': }"
  end

  on_supported_os.each do |os, facts|
    context "on #{os}" do
      let(:postfix_main_cf_path) do
        case facts[:os]['family']
        when 'FreeBSD' then '/usr/local/etc/postfix/main.cf'
        else '/etc/postfix/main.cf'
        end
      end
      let(:facts) do
        facts
      end

      context 'when not passing value' do
        it 'fails' do
          expect do
            is_expected.to contain_concat__fragment('postfix main.cf foo')
          end.to raise_error(Puppet::Error, %r{can not be empty if ensure = present})
        end
      end

      context 'when passing wrong value for ensure' do
        let(:params) { { value: 'bar', ensure: 'running' } }

        it 'fails' do
          expect do
            is_expected.to contain_concat__fragment('postfix main.cf foo')
          end.to raise_error(Puppet::Error, %r{got 'running'})
        end
      end

      context 'when ensuring presence' do
        let(:params) { { value: 'bar' } }

        it { is_expected.to contain_concat__fragment('postfix main.cf foo').with(target: postfix_main_cf_path, order: '50_foo', content: "foo = bar\n") }
        it { is_expected.to contain_postfix__config('foo').that_notifies('Class[postfix::service]') }
      end

      context 'when ensuring blank' do
        let(:params) { { ensure: 'blank' } }

        it { is_expected.to contain_concat__fragment('postfix main.cf foo').with_content("foo =\n") }
      end

      context 'when ensuring absence' do
        let(:params) { { ensure: 'absent' } }

        it { is_expected.not_to contain_concat__fragment('postfix main.cf foo') }
      end

      context 'with a multi-line value' do
        let(:params) { { value: "a,\nb,\n  c\n" } }

        it { is_expected.to contain_concat__fragment('postfix main.cf foo').with_content("foo = a,\n    b,\n    c\n") }
      end
    end
  end
end
