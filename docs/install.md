# Install ReBlood / 安装 ReBlood

Blood 0.0.26 的 `blood pkg add` 用于引入库依赖。安装 ReBlood 只需一个可执行文件，无需修改应用的 `package.blood`。支持 macOS arm64、Linux arm64 和 Linux x86_64。

## Source / 源码

Install [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26) and Clang 16+. Keep the checkout outside the app. Run these commands from your app directory, choosing one install mode.

先准备 Blood 0.0.26 和 Clang 16+。在应用目录运行以下命令，把源码放在应用目录之外。首次构建需要联网获取锁定的依赖。

```sh
git clone https://github.com/Chanzhaoyu/reblood.git "$HOME/reblood-src"
```

| Scope / 范围 | Command / 命令 | Executable / 程序 |
| --- | --- | --- |
| User / 当前用户 | `sh "$HOME/reblood-src/install.sh" --source` | `~/.local/bin/reblood` |
| Project / 当前项目 | `sh "$HOME/reblood-src/install.sh" --source --project` | `./bin/reblood` |
| Custom / 自定义 | `sh "$HOME/reblood-src/install.sh" --source --dir /usr/local/bin` | `/usr/local/bin/reblood` |

Use a writable destination. For a user install, add `export PATH="$HOME/.local/bin:$PATH"` to your shell profile. To upgrade, update the checkout and repeat the command. To uninstall, remove the executable listed above.

选择可写目录。用户级安装可将上面的 PATH 命令写入 shell 配置。更新源码后再次安装即可升级，卸载时删除对应的可执行文件。项目安装建议将 `/bin/reblood` 和 `/tmp/` 加到应用的 `.gitignore`。

## Homebrew

仓库自身作为 tap，首次安装需要显式指定仓库地址。安装命令会自动识别平台。升级和卸载示例适用于 macOS，Linux 将 `--cask` 换成 `--formula`。

```sh
brew tap chanzhaoyu/reblood https://github.com/Chanzhaoyu/reblood.git
if [ "$(uname -s)" = Darwin ]; then
  brew install --cask chanzhaoyu/reblood/reblood
else
  brew install --formula chanzhaoyu/reblood/reblood
fi
```

升级与卸载

```sh
brew upgrade --cask chanzhaoyu/reblood/reblood
brew uninstall --cask chanzhaoyu/reblood/reblood
```

## Release archives / 发布包

Install a specific release with `sh install.sh --version X.Y.Z`. Add `--project` or `--dir DIR` to change the destination and `--sha256 HASH` to pin the archive checksum.

脚本默认从 [Chanzhaoyu/reblood](https://github.com/Chanzhaoyu/reblood/releases) 下载匹配系统和架构的归档，验证 SHA-256 和程序版本后替换旧文件。维护者可查看[打包流程](release/README.md)。


可从 [最新版本](https://github.com/Chanzhaoyu/reblood/releases/latest) 下载平台归档、`SHA256SUMS.txt` 和 `install.sh`。在空目录中校验并手动解压，以下以 macOS 15+ Apple Silicon 为例。Linux 可将平台名换成 `linux-arm64` 或 `linux-x86_64`，版本号须与下载的版本一致。

```sh
archive=reblood-0.1.0-macos-arm64.tar.gz
awk -v f="$archive" '$2 == f' SHA256SUMS.txt | shasum -a 256 -c - &&
  tar -xzf "$archive" reblood &&
  ./reblood --version
```

[README](../README.zh-CN.md) 中的一键命令使用最新版随附的安装脚本。也可先检查脚本再运行 `sh install.sh` 或 `sh install.sh --project`。脚本默认安装与其一起发布的版本，支持 `--version X.Y.Z` 和 `--dir DIR`。从源码仓库直接运行脚本时须指定 `--source` 或版本号。
