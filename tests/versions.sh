#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/docs" "$tmp/scripts"
cp package.blood package.lock main.blood README*.md CHANGELOG.md install.sh "$tmp/"
cp docs/{install,usage}.md "$tmp/docs/"
cp scripts/{versions.py,release-installer.sh} "$tmp/scripts/"
cd "$tmp"
verify() { python3 scripts/versions.py "$@"; }
reject() {
    if verify "$@" >log 2>&1; then echo "Unexpected version check success: $*"; exit 1; fi
}
verify
reject --tag v0.0.0-invalid
sed -E 's/version: "[0-9.]+"/version: "99.88.77"/' package.blood >next
mv next package.blood
reject
verify --sync
grep -q 'VERSION: str = "99.88.77"' main.blood
grep -q 'archive=reblood-99.88.77-macos-arm64.tar.gz' docs/install.md
reject --tag v99.88.77
echo '## [99.88.77](https://github.com/Chanzhaoyu/reblood/releases/tag/v99.88.77)' >> CHANGELOG.md
verify --tag v99.88.77
echo 'release_version=' >> install.sh
reject
grep -q 'installer' log
sed -E 's@refs/tags/v[0-9.]+@refs/tags/v0.0.0@' package.lock >next
mv next package.lock
reject
grep -q 'stale lock' log
echo 'PASS: mismatched versions, tag, changelog, installer and dependency pins rejected'
