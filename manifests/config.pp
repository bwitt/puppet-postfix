# @summary Set values in Postfix config file
#
# Add an option to the Postfix main configuration file (main.cf).
# Puppet manages the whole file, which only contains the options declared with
# this type, sorted by name.
#
# @example Set value for smtp_use_tls
#   postfix::config { 'smtp_use_tls':
#     ensure => 'present',
#     value  => 'yes',
#   }
#
# @example Set a config parameter with empty value
#   postfix::config { 'relayhost':
#     ensure => 'blank',
#   }
#
# @example Configure Postfix to use TLS as a client
#   postfix::config {
#     'smtp_tls_mandatory_ciphers':       value   => 'high';
#     'smtp_tls_security_level':          value   => 'secure';
#     'smtp_tls_CAfile':                  value   => '/etc/pki/tls/certs/ca-bundle.crt';
#     'smtp_tls_session_cache_database':  value   => 'btree:${data_directory}/smtp_tls_session_cache';
#   }
#
# @example Configure Postfix to disable the vrfy command
#   postfix::config { 'disable_vrfy_command':
#     ensure  => present,
#     value   => 'yes',
#   }
#
# @param ensure
#   Defines if the config parameter is present, absent or blank.
#   'absent' leaves the parameter out of main.cf, so Postfix uses its built-in default.
#   The special value 'blank' writes the parameter with an empty value.
#   Example: `blank`
#
# @param value
#   A string that can contain any text to be used as the configuration value.
#   Example: `btree:${data_directory}/smtp_tls_session_cache`.
#
define postfix::config (
  Optional[String] $value  = undef,
  Enum['present', 'absent', 'blank'] $ensure = 'present',
) {
  include postfix

  if ($ensure == 'present') {
    assert_type(Pattern[/^.+$/], $value) |$e, $a| {
      fail "value for parameter: ${title} can not be empty if ensure = present"
    }
  }

  if (!defined(Class['postfix'])) {
    fail 'You must define class postfix before using postfix::config!'
  }

  # Turn embedded newlines into continuation lines so a value can't add another parameter
  $content = $ensure ? {
    'present' => "${name} = ${value.rstrip.regsubst(/\n[ \t]*/, "\n    ", 'G')}\n",
    'blank'   => "${name} =\n",
    default   => undef,
  }

  if $content {
    concat::fragment { "postfix main.cf ${title}":
      target  => "${postfix::confdir}/main.cf",
      order   => "50_${name}",
      content => $content,
    }
  }

  Postfix::Config[$title] ~> Class['postfix::service']
}
