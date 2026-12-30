class Reblood < Formula
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood"
  version "0.1.3"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
    depends_on macos: :sequoia
    url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.3/reblood-0.1.3-macos-arm64.tar.gz"
    sha256 "fc35d67002726620e65406eccc178c72d7fb591a2b6f745f9fd1334aad3c73ef"
  end

  on_linux do
    on_arm do
      url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.3/reblood-0.1.3-linux-arm64.tar.gz"
      sha256 "e05a5328bc0679889e4bf7c1fc74cd0496c4c3a02690bce26c9d0da7e53c3965"
    end
    on_intel do
      url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.3/reblood-0.1.3-linux-x86_64.tar.gz"
      sha256 "713e1eb6c9e22f4b4181e6e4df5911b74bd396ea7c58a1e25c913faf5ebc24ae"
    end
  end

  def install
    bin.install "reblood"
  end

  test do
    assert_equal "reblood #{version}", shell_output("#{bin}/reblood --version").strip
    system bin/"reblood", "init"
    assert_path_exists testpath/".reblood.toml"
  end
end
