class Reblood < Formula
  desc "Rebuild and restart Blood applications on save"
  homepage "https://github.com/Chanzhaoyu/reblood"
  version "0.1.2"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
    depends_on macos: :sequoia
    url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.2/reblood-0.1.2-macos-arm64.tar.gz"
    sha256 "1b46dd22a6536330a25a1c5ea2399baafaa5310793c0f0b572d76712f72b4a67"
  end

  on_linux do
    on_arm do
      url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.2/reblood-0.1.2-linux-arm64.tar.gz"
      sha256 "5915926f5741e3b2d0fcaa1bb8595d7af0fd9dc598963031d49766bd55aeaef9"
    end
    on_intel do
      url "https://github.com/Chanzhaoyu/reblood/releases/download/v0.1.2/reblood-0.1.2-linux-x86_64.tar.gz"
      sha256 "c126c2c66e0e6f27faf2e9ed226d326efb6fa921785cb5457e921c34ccc8e71f"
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
