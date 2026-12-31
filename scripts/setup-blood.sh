#!/usr/bin/env bash
# Isolated CI installation. Do not change the developer's default toolchain.
set -euo pipefail
source "$(dirname "$0")/sha256.sh"
version=0.0.28
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)
    host=macos-arm64
    sha=67037f4b13d6e8eacfd9f320dac2a02f9f6fe393263bed06d02ba281db2d9ee1 ;;
  Linux-x86_64)
    host=linux-x86_64
    sha=6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b ;;
  Linux-aarch64|Linux-arm64)
    host=linux-arm64
    sha=657610f36a2c0b04148a651f2f1308f58ef304e11f2991a4b7e0ad2207db1bce ;;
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
