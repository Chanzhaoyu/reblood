cask "reblood" do
  version "0.1.2"
  sha256 "1b46dd22a6536330a25a1c5ea2399baafaa5310793c0f0b572d76712f72b4a67"

  url "https://github.com/Chanzhaoyu/reblood/releases/download/v#{version}/reblood-#{version}-macos-arm64.tar.gz"
  name "ReBlood"
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood/"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  binary "reblood"
end
