# Postfix Puppet Module

[![License](https://img.shields.io/github/license/voxpupuli/puppet-postfix.svg)](https://github.com/voxpupuli/puppet-postfix/blob/master/LICENSE)
[![Puppet Forge Version](http://img.shields.io/puppetforge/v/puppet/postfix.svg)](https://forge.puppetlabs.com/puppet/postfix)
[![Puppet Forge Downloads](http://img.shields.io/puppetforge/dt/puppet/postfix.svg)](https://forge.puppetlabs.com/puppet/postfix)
[![Build Status](https://github.com/voxpupuli/puppet-postfix/workflows/CI/badge.svg)](https://github.com/voxpupuli/puppet-postfix/actions?query=workflow%3ACI)
[![Donated by Camptocamp](https://img.shields.io/badge/donated%20by-camptocamp-fb7047.svg)](#transfer-notice)

## Features

* Configure postfix as mta or satellite
* Support for amavis scanner config
* Dovecot as the local delivery agent config
* Support Schleuder GPG-enabled mailing list
* Sympa mailing list management software
* Support for mailman
* Support for LDAP

## main.cf

Puppet manages the whole `main.cf`. It only contains the settings in the
`configs` parameter or declared with `postfix::config`, plus the ones this
module sets, sorted by name.

The module data sets `postfix::configs` to the settings each supported OS (and
Solaris) packages in `main.cf` that differ from Postfix's built-in defaults,
such as `compatibility_level` and TLS. `postfix::configs` is merged across Hiera
levels, so set your own keys in Hiera. A key replaces a default and
`ensure: absent` drops it:

```yaml
postfix::configs:
  smtpd_banner:
    value: '$myhostname ESMTP'
  smtpd_tls_security_level:
    value: 'encrypt'
  biff:
    ensure: 'absent'
```

Passing `configs` to a resource-like declaration, such as
`class { 'postfix': configs => {...} }`, skips Hiera and drops every packaged
default, including `compatibility_level`.

### Upgrading from Augeas-managed main.cf

Earlier versions edited the existing `main.cf` one setting at a time with
Augeas. Now every setting Puppet does not declare is removed on the first run,
including hand edits and settings written by other tools.

* Preview the change with `puppet agent -t --noop`: the diff of `main.cf` lists
  every line that would be removed. Move the ones you need into `configs`.
* Declaring `postfix::config` directly for a setting the module data sets, such
  as `smtpd_tls_cert_file`, fails as a duplicate declaration. Set it in
  `configs` instead.
* `postfix::configs` is now merged across Hiera levels instead of the most
  specific level replacing the others.
* `main.cf` is a `concat` resource, not a `file`. Code that refers to
  `File['/etc/postfix/main.cf']` fails to compile; use
  `Concat['/etc/postfix/main.cf']` instead. Other edits to `main.cf`, such as
  your own `augeas` resources, are reverted on every run.
* The `maincf_source` parameter is removed.

## `$` in Postfix maps

Postfix expands `$name` only in `main.cf` parameter values (see
[postconf(5)](https://www.postfix.org/postconf.5.html)). Entries in lookup
tables such as `/etc/postfix/virtual` are literal text.

The Augeas lens `Postfix_Virtual.lns` cannot store a `$` character:

* `postfix::virtual` fails when the pattern or a destination contains `$`.
* `postfix::satellite` creates a virtual alias from `$postfix::myorigin`.
  With `myorigin => '$mydomain'` the alias is `@$mydomain`, so the catalog
  fails. Use a literal `myorigin` instead.

If a virtual entry really needs `$`, manage the file with a `file` resource
and build the indexed map with `postfix::hash`.

## Supported OS

See [metadata.json](https://github.com/voxpupuli/puppet-postfix/blob/master/metadata.json) for supported OS versions.

## Dependencies

See [metadata.json](https://github.com/voxpupuli/puppet-postfix/blob/master/metadata.json) for dependencies.

## Puppet

The supported Puppet versions are listed in the [metadata.json](https://github.com/voxpupuli/puppet-postfix/blob/master/metadata.json)

## REFERENCES

Please see [REFERENCE.md](https://github.com/voxpupuli/puppet-postfix/blob/master/REFERENCE.md) for more details.

## Contributing

Please report bugs and feature request using [GitHub issue
tracker](https://github.com/voxpupuli/puppet-postfix/issues).

For pull requests, it is very much appreciated to check your Puppet manifest
with [puppet-lint](https://github.com/puppetlabs/puppet-lint/) to follow the recommended Puppet style guidelines from the
[Puppet Labs style guide](https://www.puppet.com/docs/puppet/latest/style_guide.html).


## Transfer Notice

This plugin was originally authored by [Camptocamp](http://www.camptocamp.com).
The maintainer preferred that Puppet Community take ownership of the module for future improvement and maintenance.
Existing pull requests and issues were transferred over, please fork and continue to contribute here instead of Camptocamp.

Previously: https://github.com/camptocamp/puppet-postfix
