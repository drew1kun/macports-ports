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

## Signed repository deployment

Repository deployment and package upgrades are separate operations.

### Prepare deployment on the development workstation

The Git working tree must be clean and HEAD must have a valid
GPG signature.

    scripts/prepare-deployment.sh <ssh-host> <remote-deployment-directory>

The preparation script:
- Verifies the Git commit signature.
- Creates an archive of the committed repository.
- Signs the archive using the configured Git signing key.
- Generates a SHA-256 checksum.
- Transfers the deployment artifacts using rsync over SSH.

The local deployment directory can be overridden using DEPLOY_ROOT.

### Deploy on the target host

    deploy-local-ports.sh <archive> <signing-fingerprint> <gnupg-directory>

The receiver must itself be obtained from an authenticated source.
The signing fingerprint must be established independently of the
transferred archive.

The receiver:
- Authenticates the archive against the expected signing fingerprint.
- Copies the authenticated archive into root-owned staging.
- Verifies its SHA-256 checksum again.
- Extracts and indexes the repository.
- Preserves the previous repository as a rollback backup.
- Activates the new repository.

The deployment target is:

    /opt/local/etc/macports/local-ports

The receiver does not modify sources.conf, install packages,
upgrade packages or restart services.

### Upgrade packages separately

After successful deployment, inspect the available package versions:

    port outdated
    port info mpd

Upgrade MPD explicitly when appropriate:

    sudo port upgrade mpd

For installations using +user_agent, manage MPD from a user
launchd session:

    port load mpd +user_agent
    port unload mpd +user_agent

From SSH sessions using the system launchd context, explicitly
target the graphical user domain using launchctl instead.
