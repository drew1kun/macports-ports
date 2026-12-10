#!/bin/bash

set -euo pipefail
umask 077

if [ "$#" -ne 3 ]; then
    echo "Usage: $0 <archive> <signing-fingerprint> <gnupg-directory>"
    exit 1
fi

archive="$1"
fingerprint="$2"
keyring="$3"

if [ "$(/usr/bin/id -u)" -eq 0 ]; then
    echo "ERROR: Run as a regular user, not root."
    exit 1
fi

test -f "$archive"
test -f "$archive.asc"
test -d "$keyring"

if ! [[ "$fingerprint" =~ ^[A-F0-9]{40}$ ]]; then
    echo "ERROR: Invalid signing fingerprint."
    exit 1
fi

gpg=$(command -v gpg)

snapshot=$(/usr/bin/mktemp -d "${TMPDIR:-/tmp}/ports-verify.XXXXXXXX")

trap '/bin/rm -rf "$snapshot"' EXIT

/bin/cp "$archive" "$snapshot/repository.tar"
/bin/cp "$archive.asc" "$snapshot/repository.tar.asc"

echo "=== AUTHENTICATE ARCHIVE ==="

"$gpg" \
    --no-options \
    --batch \
    --homedir "$keyring" \
    --status-fd 1 \
    --verify \
    "$snapshot/repository.tar.asc" \
    "$snapshot/repository.tar" |
    /usr/bin/tee "$snapshot/verification-status.txt"

/usr/bin/grep -F \
    "[GNUPG:] VALIDSIG $fingerprint " \
    "$snapshot/verification-status.txt"

checksum=$(
    /usr/bin/shasum -a 256 "$snapshot/repository.tar" |
    /usr/bin/awk '{print $1}'
)

echo "Authenticated SHA256: $checksum"

echo
echo "=== PRIVILEGED REPOSITORY DEPLOYMENT ==="

sudo /bin/bash -s -- \
    "$snapshot/repository.tar" "$checksum" <<'ROOT'

set -euo pipefail
umask 022

export PATH="/opt/local/bin:/opt/local/sbin:/usr/bin:/bin:/usr/sbin:/sbin"

archive="$1"
checksum="$2"

base="/opt/local/etc/macports"
destination="$base/local-ports"
lock="$base/.local-ports-deploy.lock"

stamp=$(/bin/date +%Y%m%d-%H%M%S)
backup="$base/.local-ports.backup-$stamp-$$"

test -d "$base"
test -x /opt/local/bin/portindex

if ! /bin/mkdir "$lock"; then
    echo "ERROR: Deployment lock already exists."
    exit 1
fi

staging=""

cleanup() {
    status=$?
    set +e

    if [ -d "$backup" ] && [ ! -e "$destination" ]; then
        echo "Restoring previous repository."
        /bin/mv "$backup" "$destination"
    fi

    if [ -n "$staging" ]; then
        /bin/rm -rf "$staging"
    fi

    /bin/rmdir "$lock"

    exit "$status"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

staging=$(/usr/bin/mktemp -d "$base/.deployment.XXXXXXXX")

/bin/cp "$archive" "$staging/repository.tar"

actual=$(
    /usr/bin/shasum -a 256 "$staging/repository.tar" |
    /usr/bin/awk '{print $1}'
)

test "$actual" = "$checksum"

echo "Privileged archive integrity: PASSED"

/bin/mkdir "$staging/repository"

/usr/bin/tar \
    --no-same-owner \
    --no-same-permissions \
    -xf "$staging/repository.tar" \
    -C "$staging/repository"

/usr/sbin/chown -R root:wheel "$staging/repository"

/bin/chmod -R go-w "$staging/repository"

/usr/bin/find "$staging/repository" \
    -type d -exec /bin/chmod 755 {} +

echo
echo "=== GENERATE PORT INDEX ==="

(
    cd "$staging/repository"
    /opt/local/bin/portindex
) 2>&1 | /usr/bin/tee "$staging/portindex.log"

test -s "$staging/repository/PortIndex"

/usr/bin/grep -Eq \
    '^[[:space:]]*Ports failed:[[:space:]]*0[[:space:]]*$' \
    "$staging/portindex.log"

echo
echo "=== ACTIVATE REPOSITORY ==="

if [ -e "$destination" ] || [ -L "$destination" ]; then
    test -d "$destination"
    test ! -L "$destination"

    /bin/mv "$destination" "$backup"

    echo "Previous repository: $backup"
fi

/bin/mv "$staging/repository" "$destination"

echo
echo "Active repository: $destination"
echo "Repository deployment: PASSED"

ROOT
