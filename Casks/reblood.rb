cask "reblood" do
  version "0.1.3"
  sha256 "fc35d67002726620e65406eccc178c72d7fb591a2b6f745f9fd1334aad3c73ef"

  url "https://github.com/Chanzhaoyu/reblood/releases/download/v#{version}/reblood-#{version}-macos-arm64.tar.gz"
  name "ReBlood"
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood/"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  binary "reblood"
end
