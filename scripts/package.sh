#!/usr/bin/env bash
# Build one native archive in a fresh output directory.
set -euo pipefail
die() { echo "package: $*" >&2; exit 1; }
[[ $# == 2 ]] || die 'Usage: bash scripts/package.sh vX.Y.Z NEW_OUTPUT_DIR'
tag=$1
[[ $tag =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || die 'Expected a stable version tag'
version=${tag#v}
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) host=macos-arm64 ;;
  Linux-x86_64) host=linux-x86_64 ;;
  Linux-aarch64|Linux-arm64) host=linux-arm64 ;;
  *) die 'No verified release target for this platform' ;;
esac
out=${2%/}
[[ -n $out ]] || die 'Choose a new output directory'
[[ $out == /* ]] || out="$PWD/$out"
[[ ! -e $out && ! -L $out ]] || die 'Choose a new output directory'
cd "$(dirname "$0")/.."
[[ $(awk -F'"' '/^[[:space:]]*version:/ { print $2 }' package.blood) == "$version" ]] || die 'Tag differs from package.blood'
blood --version | grep -F 'blood 0.0.26 '
if command -v sha256sum >/dev/null; then sha256=sha256sum
elif command -v shasum >/dev/null; then sha256=shasum
else die 'sha256sum or shasum is required'
fi
if [[ $(tar --version) == *'GNU tar'* ]]; then
  tar_owner=(--owner=0 --group=0 --numeric-owner --no-xattrs --no-acls)
else
  tar_owner=(--uid 0 --gid 0 --uname root --gname wheel --no-xattrs --no-acls)
fi
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
blood --frozen build --release -o "$tmp/reblood"
[[ $("$tmp/reblood" --version) == "reblood $version" ]] || die 'Tag differs from executable version'
cp LICENSE "$tmp/LICENSE"
sh scripts/release-installer.sh "$version" >"$tmp/install.sh"
archive="reblood-$version-$host.tar.gz"
(
  cd "$tmp"
  COPYFILE_DISABLE=1 tar "${tar_owner[@]}" -czf "$archive" reblood LICENSE
  "$sha256" "$archive" install.sh > SHA256SUMS.txt
  "$sha256" -c SHA256SUMS.txt
)
mkdir "$out"
cp "$tmp/$archive" "$tmp/install.sh" "$tmp/SHA256SUMS.txt" "$out/"
echo "Prepared $host in $out"
