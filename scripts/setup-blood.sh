#!/usr/bin/env bash
# Isolated CI installation. Do not change the developer's default toolchain.
set -euo pipefail
source "$(dirname "$0")/sha256.sh"
version=$(python3 "$(dirname "$0")/versions.py" --field toolchain)
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)
    host=macos-arm64
    sha=302e8fa1c7cdf15822870f8c4577eb7fd1f4796f06beedba6f545f2ac55007ed ;;
  Linux-x86_64)
    host=linux-x86_64
    sha=634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab ;;
  Linux-aarch64|Linux-arm64)
    host=linux-arm64
    sha=db755c912a1de54152ba1cb7bebcc0cf7266356416df4f29e650df3bae96a387 ;;
  *) echo 'Unsupported CI host' >&2; exit 1 ;;
esac
dir=$(mktemp -d "${RUNNER_TEMP:?}/blood.XXXXXXXX")
archive="blood-$version-$host.tar.gz"
curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --max-time 300 \
  "https://github.com/anomalyco/blood/releases/download/v$version/$archive" -o "$dir/$archive"
(
  cd "$dir"
  printf '%s  %s\n' "$sha" "$archive" | sha256 -c -
  tar -xzf "$archive"
  test -x ./blood && test -e ./std-store
  ./blood --version | grep -F "blood $version "
)
echo "$dir" >>"${GITHUB_PATH:?}"
