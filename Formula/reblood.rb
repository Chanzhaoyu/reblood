class Reblood < Formula
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood"
  version "0.1.1"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
    depends_on macos: :sequoia
    url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.1/reblood-0.1.1-macos-arm64.tar.gz"
    sha256 "9d6b4a0f82caa6d428714d5be619c53af2d619cea4b7c1f1f2975e5d13de1287"
  end

  on_linux do
    on_arm do
      url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.1/reblood-0.1.1-linux-arm64.tar.gz"
      sha256 "a1e58c52ae1733928051c5bed26fef7cd93aa8946d6f38686bf0af88aa8a0c76"
    end
    on_intel do
      url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.1/reblood-0.1.1-linux-x86_64.tar.gz"
      sha256 "6addc2add13fa4f102fdf104d128406c66e99186a21170631a1078a43db39206"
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
