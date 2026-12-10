#!/bin/bash

set -euo pipefail
umask 077

if [ "$#" -ne 2 ]; then
    echo "Usage: $0 <ssh-host> <remote-deployment-directory>"
    exit 1
fi

remote_host="$1"
remote_base="${2%/}"

repo=$(git rev-parse --show-toplevel)
cd "$repo"

if [ -n "$(git status --porcelain)" ]; then
    echo "ERROR: Repository working tree is not clean."
    exit 1
fi

commit=$(git rev-parse HEAD)
key=$(git config user.signingkey)

echo "=== VERIFY COMMIT SIGNATURE ==="

git --no-pager verify-commit "$commit"

deploy_root="${DEPLOY_ROOT:-$HOME/projects/macports-ports-deployment}"
deploy="$deploy_root/$commit"
archive="macports-ports-${commit}.tar"

mkdir -p "$deploy"

echo
echo "=== CREATE ARCHIVE ==="

git archive \
    --format=tar \
    --output="$deploy/$archive" \
    "$commit"

echo
echo "=== SIGN ARCHIVE ==="

gpg --batch --yes \
    --local-user "$key" \
    --armor --detach-sign \
    --output "$deploy/$archive.asc" \
    "$deploy/$archive"

gpg --verify "$deploy/$archive.asc" "$deploy/$archive"

echo
echo "=== GENERATE CHECKSUM ==="

(
    cd "$deploy"
    /usr/bin/shasum -a 256 "$archive" > SHA256SUMS
    /bin/cat SHA256SUMS
)

echo
echo "=== TRANSFER ==="

rsync -av \
    "$deploy/" \
    "$remote_host:$remote_base/$commit/"

echo
echo "=== DEPLOYMENT SUMMARY ==="

echo "Commit:      $commit"
echo "Signing key: $key"
echo "Destination: $remote_host:$remote_base/$commit"

cat "$deploy/SHA256SUMS"

echo "Deployment preparation: PASSED"
