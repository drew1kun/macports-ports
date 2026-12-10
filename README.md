# Custom MacPorts Ports

A locally maintained MacPorts repository providing updated
packages and additional build configurations.

## Objectives

- Preserve native MacPorts package management.
- Support Intel and Apple Silicon architectures.
- Minimize unnecessary dependencies.
- Authenticate upstream source releases.
- Maintain GPG-signed Git commits and release tags.
- Keep package definitions independent of individual hosts.

## Packages

| Category | Port | Version | Status |
|---|---|---|---|
| audio | mpd | 0.24.20 | Validation pending |

## MPD

Based on the official MacPorts MPD Portfile.

Upstream: https://www.musicpd.org/

### Primary server installation

    sudo port install mpd +ffmpeg +stickers +lame +mpg123 -mad

Native SMB and NFS storage support remain disabled.

Proxy database support is available through the existing
+libmpdclient variant.

### Source authentication

Upstream release archives must be verified against the
appropriate upstream signing key before updating checksums.

MPD upstream signing fingerprint:

    0392335A78083894A4301C43236E8A58C6DB4512

## Repository layout

Port definitions follow the standard MacPorts layout:

    <category>/<port-name>/Portfile

Supporting files reside in each port's files directory.

PortIndex files are generated locally and are not tracked.

## Deployment

Development and Git signing take place in the development
working tree.

Reviewed repository revisions are deployed to a separate,
root-owned local MacPorts repository:

    /opt/local/etc/macports/local-ports

The local repository takes precedence over the official
MacPorts repository.

## Maintenance

- Monitor upstream releases and official MacPorts updates.
- Authenticate new upstream source archives.
- Update versions and checksums.
- Review build options and dependencies.
- Validate compilation and runtime behavior.
- Sign commits and annotated release tags.
- Deploy verified revisions.

Remove local overrides when they are no longer necessary.

## User-level MPD service

The optional +user_agent variant installs a MacPorts-managed
LaunchAgent instead of the default system LaunchDaemon.

Install or upgrade:

    sudo port upgrade mpd +ffmpeg +stickers +lame +mpg123 -mad +user_agent

The service uses the current user's configuration:

    ~/.mpd/mpd.conf

Manage the service as the intended user, without sudo:

    port load mpd
    port unload mpd

Inspect the registered service:

    launchctl print "gui/$(id -u)/org.macports.mpd"

The service requires an appropriate user login session.
Do not enable it concurrently with another MPD service
using the same configuration, ports or persistent data.
