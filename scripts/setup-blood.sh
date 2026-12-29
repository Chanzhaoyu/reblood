#!/usr/bin/env bash
# Isolated CI installation. Do not change the developer's default toolchain.
set -euo pipefail
version=0.0.26
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64)
    host=macos-arm64
    sha=d057a989731a975d68da322a5cee546b72dff5a0553ae9a7df0bf3cdbe2bf028 ;;
  Linux-x86_64)
    host=linux-x86_64
    sha=48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6 ;;
  Linux-aarch64|Linux-arm64)
    host=linux-arm64
    sha=5dfb7513c951b806aa32caf6c2bfedefd07e509571634624f5f27062ad219870 ;;
  *) echo 'Unsupported CI host' >&2; exit 1 ;;
esac
dir=$(mktemp -d "${RUNNER_TEMP:?}/blood.XXXXXXXX")
archive="blood-$version-$host.tar.gz"
curl --proto '=https' --proto-redir '=https' -fsSL --retry 3 --max-time 300 \
  "https://github.com/anomalyco/blood/releases/download/v$version/$archive" -o "$dir/$archive"
(
  cd "$dir"
  if command -v sha256sum >/dev/null; then sha256=sha256sum
  else sha256=shasum
  fi
  printf '%s  %s\n' "$sha" "$archive" | "$sha256" -c -
  tar -xzf "$archive"
  test -x ./blood && test -e ./std-store
  ./blood --version | grep -F "blood $version "
)
echo "$dir" >>"${GITHUB_PATH:?}"
