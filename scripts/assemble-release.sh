#!/usr/bin/env bash
# Verify three platform archives and write the combined release checksum list.
set -euo pipefail
die() { echo "assemble: $*" >&2; exit 1; }
[[ $# == 1 ]] || die 'Usage: bash scripts/assemble-release.sh STAGING_DIR'
cd "$(dirname "$0")/.."
version=$(awk -F'"' '/^[[:space:]]*version:/ { print $2 }' package.blood)
dir=$1
[[ $dir == /* ]] || dir="$PWD/$dir"
[[ -d $dir ]] || die 'Missing staging directory'
[[ $(cat "$dir/install.sh") == "$(cat install.sh)" ]] || die 'Installer differs from the source tree'
files=()
for host in macos-arm64 linux-x86_64 linux-arm64; do
  archive="reblood-$version-$host.tar.gz"
  [[ -f "$dir/$archive" && ! -L "$dir/$archive" ]] || die "Missing or invalid $archive"
  entries=$(tar -tzf "$dir/$archive" | LC_ALL=C sort | tr '\n' ' ')
  [[ $entries == 'LICENSE reblood ' ]] || die "Unexpected archive contents for $host: $entries"
  files+=("$archive")
done
files+=(install.sh)
cd "$dir"
sums=$(mktemp ".SHA256SUMS.XXXXXXXX")
trap 'rm -f "$sums"' EXIT
if command -v sha256sum >/dev/null; then
  for file in "${files[@]}"; do sha256sum "$file" >>"$sums"; done
  mv "$sums" SHA256SUMS.txt
  sha256sum -c SHA256SUMS.txt
else
  command -v shasum >/dev/null || die 'A SHA-256 tool is required'
  for file in "${files[@]}"; do shasum -a 256 "$file" >>"$sums"; done
  mv "$sums" SHA256SUMS.txt
  shasum -a 256 -c SHA256SUMS.txt
fi
chmod 644 SHA256SUMS.txt
trap - EXIT
echo "Verified release assets in $dir"
