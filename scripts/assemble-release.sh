#!/usr/bin/env bash
# Verify four platform archives and write the combined release checksum list.
set -euo pipefail
die() { echo "assemble: $*" >&2; exit 1; }
[[ $# == 1 ]] || die 'Usage: bash scripts/assemble-release.sh STAGING_DIR'
cd "$(dirname "$0")/.."
source scripts/sha256.sh
version=$(awk -F'"' '/^[[:space:]]*version:/ { print $2 }' package.blood)
dir=$1
[[ $dir == /* ]] || dir="$PWD/$dir"
[[ -d $dir ]] || die 'Missing staging directory'
[[ -f "$dir/install.sh" && ! -L "$dir/install.sh" ]] || die 'Missing or invalid installer'
sh scripts/release-installer.sh "$version" | cmp - "$dir/install.sh" || die 'Installer differs from the source tree'
files=()
for host in macos-arm64 linux-x86_64 linux-arm64 windows-x86_64; do
  binary=reblood
  if [[ $host == windows-x86_64 ]]; then binary=reblood.exe; fi
  archive="reblood-$version-$host.tar.gz"
  [[ -f "$dir/$archive" && ! -L "$dir/$archive" ]] || die "Missing or invalid $archive"
  entries=$(tar -tzf "$dir/$archive" | LC_ALL=C sort | tr '\n' ' ')
  [[ $entries == "LICENSE $binary " ]] || die "Unexpected archive contents for $host: $entries"
  tar -xOzf "$dir/$archive" LICENSE | cmp - LICENSE || die "Unexpected license for $host"
  files+=("$archive")
done
files+=(install.sh)
template="$PWD/docs/release/reblood.rb.in"
cd "$dir"
# The publish job uploads every *.tar.gz in this directory.
archives=(*.tar.gz)
[[ ${#archives[@]} == 4 ]] || die 'Unexpected extra archive'
for output in SHA256SUMS.txt reblood.rb reblood.exe; do
  [[ ! -L $output && ( ! -e $output || -f $output ) ]] || die "Invalid output: $output"
done
sums=$(mktemp ".SHA256SUMS.XXXXXXXX")
trap 'rm -f "$sums"' EXIT
# Publish the same executable that passed the Windows archive smoke test.
tar -xOzf "reblood-$version-windows-x86_64.tar.gz" reblood.exe >reblood.exe
[[ -s reblood.exe ]] || die 'Empty Windows executable'
sha256 "${files[@]}" reblood.exe >"$sums"
digest() {
  awk -v file="reblood-$version-$1.tar.gz" '$2 == file { print $1 }' "$sums"
}
sed -e "s/@VERSION@/$version/g" \
    -e "s/@MAC_ARM@/$(digest macos-arm64)/" \
    -e "s/@LINUX_ARM@/$(digest linux-arm64)/" \
    -e "s/@LINUX_INTEL@/$(digest linux-x86_64)/" "$template" >reblood.rb
sha256 reblood.rb >>"$sums"
sha256 -c "$sums"
chmod 644 "$sums"
mv "$sums" SHA256SUMS.txt
trap - EXIT
echo "Verified release assets in $dir"
