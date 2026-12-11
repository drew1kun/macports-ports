# Custom MacPorts Ports

A custom MacPorts repository providing updated packages and
additional build configurations for Intel and Apple Silicon Macs.

All commits and annotated release tags must be GPG-signed.

## Packages

| Category | Port | Version |
|---|---|---|
| audio | mpd | 0.24.20 |

## Repository setup

Clone the public repository:

    sudo git clone https://github.com/drew1kun/macports-ports.git /opt/local/etc/macports/local-ports

Generate the local PortIndex:

    cd /opt/local/etc/macports/local-ports
    sudo portindex

Add the following entry before the official repository in
`/opt/local/etc/macports/sources.conf`:

    file:///opt/local/etc/macports/local-ports

## Repository updates

Synchronize both the custom and official MacPorts repositories:

    sudo port selfupdate

Inspect available upgrades:

    port outdated

Custom ports should be built from source:

    sudo port -s upgrade mpd

## Repository authentication

All commits and annotated release tags must be GPG-signed.

Repository signing fingerprint:

    6E328BAAF22ED2B1A70523FF4D112762B8EE549B

GitHub branch protection enforces signed commits on main.

Native MacPorts Git synchronization uses HTTPS but does not
independently verify Git commit signatures against a pinned key.

MacPorts verifies downloaded source archives against the
checksums specified in each Portfile.

## MPD

Based on the official MacPorts MPD Portfile.

Upstream: https://www.musicpd.org/

### Installation

System service:

    sudo port install mpd +ffmpeg +stickers +lame +mpg123 -mad

User service:

    sudo port install mpd +ffmpeg +stickers +lame +mpg123 -mad +user_agent

Native SMB and NFS storage support are currently disabled.

Proxy database support is available through the +libmpdclient variant.

Inspect available variants:

    port variants mpd

### Upgrades

    port outdated mpd
    sudo port -s upgrade mpd

### System service

Configuration:

    /opt/local/etc/mpd.conf

Service management:

    sudo port load mpd
    sudo port unload mpd

### User service

The +user_agent variant installs a MacPorts-managed LaunchAgent.

Configuration:

    ~/.mpd/mpd.conf

Manage from the intended user's login session without sudo:

    port load mpd +user_agent
    port unload mpd +user_agent

From SSH sessions using the system launchd context:

    launchctl enable "gui/$(id -u)/org.macports.mpd"
    launchctl bootstrap "gui/$(id -u)" /Library/LaunchAgents/org.macports.mpd.plist
    launchctl bootout "gui/$(id -u)/org.macports.mpd"

Service status:

    launchctl print "gui/$(id -u)/org.macports.mpd"

Do not run multiple MPD instances using the same configuration,
network ports or persistent data.

### Upstream source authentication

MPD upstream signing fingerprint:

    0392335A78083894A4301C43236E8A58C6DB4512

Authenticate upstream release archives before updating Portfile checksums.

## Maintenance

- Monitor upstream releases and official MacPorts updates.
- Authenticate upstream sources.
- Minimize unnecessary dependencies.
- Validate compilation and runtime behavior.
- Sign commits and annotated release tags.
- Remove local overrides when no longer necessary.

PortIndex files are generated locally and are not tracked.

Package management and service management remain native to MacPorts.

## Tor

Custom version: 0.4.9.18.

Based on the official MacPorts Portfile, retaining its dependencies,
dedicated _tor service account and native LaunchDaemon.

The upstream source archive was authenticated against a SHA256
manifest signed by both David Goulet and Alexander Færøy.

The obsolete Darwin static archive patch was removed because its
functionality is now implemented upstream.

Install from source:

    sudo port -s install tor

## torsocks

Custom version: 2.5.0.

The source archive matches the Homebrew SHA256 checksum and the
upstream Git release tree at commit:

    7868aab684ce503ed7efa72a0d79e41a8f67ac65

The upstream release tag is unsigned. Independent OpenPGP
authentication of this release was not established.

Retains the macOS accept4 compatibility patch and the
gethostbyaddr_r test compatibility patch.

Install from source:

    sudo port -s install torsocks

### torsocks Darwin descriptor-passing restriction

Starting with torsocks 2.5.0 revision 2, a Darwin-specific
patch rejects UNIX socket recvmsg() calls requesting
ancillary data with EACCES.

Darwin returns placeholder descriptor values when SCM_RIGHTS
messages are inspected using MSG_PEEK. This prevents the
original torsocks implementation from reliably identifying
transferred INET sockets.

This is a conservative compatibility workaround.
Legitimate UNIX socket ancillary-data reception is also
prohibited. Ordinary recvmsg() calls without ancillary
data buffers remain supported.

Experimental validation on Intel macOS 15.8 (Darwin 24.6.0):
- Unit tests: 6/6 passed.
- Integration tests: 5/5 passed.
- INET descriptor rejection test: passed.

This patch does not provide comprehensive network isolation.

### Tor dependency isolation and service supervision

Starting with Tor 0.4.9.18 revision 1:

- External libscrypt detection is explicitly disabled to
  prevent accidental linkage against unmanaged libraries.
- Existing scrypt-encrypted keys are not supported by
  this build's secret-to-key implementation.
- Native MacPorts executable StartupItems replace the
  inherited shell-based startup and shutdown wrapper.
- Tor runs in the foreground under daemondo supervision.
- Automatic service loading upon activation is disabled.
- The existing _tor service account is retained.

Service management:

    sudo port load tor
    sudo port unload tor

### Known torsocks runtime limitation on macOS

Runtime testing on Intel macOS 15.8 demonstrated that
torsocks 2.5.0 revision 2 can load its interception library
successfully while failing to intercept network connections.

Both curl and Python socket tests demonstrated incomplete
interception. Passing upstream tests does not establish
reliable runtime traffic isolation.

Do not rely on torsocks for privacy-sensitive connections
on this platform until the interception defect is resolved.

Use application-native SOCKS5 proxy support with remote
DNS resolution where available.

The Tor daemon itself is unaffected by this limitation.
