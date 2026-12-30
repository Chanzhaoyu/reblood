#!/bin/sh
# Use the same macOS archive pinned in the release formula.
set -eu
version=$(awk -F'"' '/^  version "/ {print $2}' "$1")
hash=$(awk -F'"' '/macos-arm64.tar.gz"/ {getline; print $2}' "$1")
printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'
printf '%s\n' "$hash" | grep -Eq '^[a-f0-9]{64}$'
cat <<RUBY
cask "reblood" do
  version "$version"
  sha256 "$hash"

  url "https://github.com/Chanzhaoyu/reblood/releases/download/v#{version}/reblood-#{version}-macos-arm64.tar.gz"
  name "ReBlood"
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood/"

  depends_on arch: :arm64
  depends_on macos: ">= :sequoia"

  binary "reblood"
end
RUBY
