cask "reblood" do
  version "0.1.1"
  sha256 "9d6b4a0f82caa6d428714d5be619c53af2d619cea4b7c1f1f2975e5d13de1287"

  url "https://github.com/Chanzhaoyu/reblood/releases/download/v#{version}/reblood-#{version}-macos-arm64.tar.gz"
  name "ReBlood"
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood/"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  binary "reblood"
end
