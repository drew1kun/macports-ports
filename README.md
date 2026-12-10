# Custom MacPorts Ports

A custom MacPorts repository providing updated packages and
additional build configurations for Intel and Apple Silicon Macs.

All commits and annotated release tags must be GPG-signed.

## Packages

| Category | Port | Version |
|---|---|---|
| audio | mpd | 0.24.20 |

## Repository setup

Repository URL:

    https://github.com/drew1kun/macports-ports.git

Local repository:

    /opt/local/etc/macports/local-ports

Clone over HTTPS without authentication, initially without checkout.
Authenticate the Git commits before checking out and indexing the
repository.

Add the following source before the official repository in
`/opt/local/etc/macports/sources.conf`:

    file:///opt/local/etc/macports/local-ports [nosync]

The nosync flag prevents automatic synchronization without
GPG signature verification.

## Repository authentication

Repository signing fingerprint:

    6E328BAAF22ED2B1A70523FF4D112762B8EE549B

Import the independently authenticated public signing key into a
dedicated root-owned GPG keyring:

    /opt/local/etc/macports/local-ports-gnupg

Private signing keys must remain on the development workstation.

## Repository updates

Execute as root using the appropriate Git and GPG executables.
The following example assumes MacPorts Git and GPG Suite.

```bash
set -euo pipefail

export GNUPGHOME=/opt/local/etc/macports/local-ports-gnupg
export PATH="/opt/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
export GIT_TERMINAL_PROMPT=0

cd /opt/local/etc/macports/local-ports

test -z "$(git status --porcelain)"

git fetch origin main

new=$(git rev-parse FETCH_HEAD)

git merge-base --is-ancestor HEAD "$new"

commits=$(git rev-list "HEAD..$new")

for commit in $commits; do
    git -c gpg.format=openpgp \
        -c gpg.program=/usr/local/bin/gpg \
        verify-commit --raw "$commit" 2>&1 |
        grep -F '[GNUPG:] VALIDSIG 6E328BAAF22ED2B1A70523FF4D112762B8EE549B '
done

git checkout --detach "$new"
portindex
```

For an initial clone, verify all commits reachable from the selected
revision before the first checkout.

Do not install or upgrade packages if authentication or indexing fails.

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
    sudo port upgrade mpd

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
