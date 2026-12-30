#!/usr/bin/env bash
# Install the pinned cross linker in an isolated directory.
set -euo pipefail
source "$(dirname "$0")/sha256.sh"
die() { echo "zig: $*" >&2; exit 1; }
version=0.17.1
host=x86_64-linux
archive="zig-${host}-${version}.tar.xz"
digest=3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a
[[ $(uname -s)-$(uname -m) == Linux-x86_64 ]] || die 'Cross linker requires x86_64 Linux'
base="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/reblood-zig"
root="$base/zig-${host}-${version}"
mkdir -p "$base"
if [[ ! -x $root/zig ]]; then
  tmp=$(mktemp -d "$base/.download.XXXXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  curl -q --proto '=https' --proto-redir '=https' -fsSL --retry 3 --max-time 300 \
    "https://ziglang.org/download/$version/$archive" -o "$tmp/$archive"
  (cd "$tmp" && printf '%s  %s\n' "$digest" "$archive" | sha256 -c -)
  tar -xJf "$tmp/$archive" -C "$base"
  rm -rf "$tmp"
  trap - EXIT
fi
[[ -x $root/zig ]] || die 'Extracted Zig binary is missing'
if [[ -n ${GITHUB_PATH:-} ]]; then
  echo "$root" >>"$GITHUB_PATH"
else
  echo "$root"
fi
