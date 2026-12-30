#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
blood --version | grep -F 'blood 0.0.26 '
clang --version
blood pkg fetch
blood --frozen check
blood --frozen test
blood --frozen lint
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
blood --frozen build --release -o "$tmp/reblood"
"$tmp/reblood" --version
bash tests/local.sh "$tmp/reblood"
bash tests/features.sh "$tmp/reblood"
bash tests/config.sh "$tmp/reblood"
bash tests/lifecycle.sh "$tmp/reblood"
bash tests/release.sh
bash prototypes/entries.sh
bash prototypes/run.sh "$tmp/reblood"
if [[ $(uname -s) == Linux ]]; then bash prototypes/faults.sh "$tmp/reblood"; fi
blood --frozen check
