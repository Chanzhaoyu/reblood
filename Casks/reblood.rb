cask "reblood" do
  version "0.1.0"
  sha256 "c773476ef21ade0071a789e9012ed67424e1d45f8c5bfbe91fbb436042781c62"

  url "https://github.com/Chanzhaoyu/reblood/releases/download/v#{version}/reblood-#{version}-macos-arm64.tar.gz"
  name "ReBlood"
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood/"

  depends_on arch: :arm64
  depends_on macos: ">= :sequoia"

  binary "reblood"
end
