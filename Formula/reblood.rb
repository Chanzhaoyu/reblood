class Reblood < Formula
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood"
  version "0.1.0"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
    depends_on macos: :sequoia
    url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.0/reblood-0.1.0-macos-arm64.tar.gz"
    sha256 "c773476ef21ade0071a789e9012ed67424e1d45f8c5bfbe91fbb436042781c62"
  end

  on_linux do
    on_arm do
      url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.0/reblood-0.1.0-linux-arm64.tar.gz"
      sha256 "0a9293228cfbd9c74df796db564a321a52c3f49f52a80b002088fe9df46c3e69"
    end
    on_intel do
      url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.0/reblood-0.1.0-linux-x86_64.tar.gz"
      sha256 "9d4780bcb779552fd0a9d3f4c2c29125dddb6d84e6dd042d7ee05d55f5ab3d8d"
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
