#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/versions.py
blood --version | grep -F "blood $(python3 scripts/versions.py --field toolchain) "
clang --version
blood pkg fetch
blood --frozen check
blood --frozen test
blood --frozen lint
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
blood --frozen build --release -o "$tmp/reblood"
[[ $("$tmp/reblood" --version) == "reblood $(python3 scripts/versions.py --field version)" ]]
bash tests/local.sh "$tmp/reblood"
bash tests/features.sh "$tmp/reblood"
bash tests/diagnostics.sh "$tmp/reblood"
bash tests/config.sh "$tmp/reblood"
bash tests/lifecycle.sh "$tmp/reblood"
bash tests/versions.sh
bash tests/release.sh
bash tests/http.sh "$tmp/reblood"
if [[ $(uname -s) == Linux ]]; then bash tests/faults.sh "$tmp/reblood"; fi
blood --frozen check
