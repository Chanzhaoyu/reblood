# Install ReBlood / 安装 ReBlood

Release binaries support macOS 15+ on Apple Silicon, Linux on arm64 or x86_64 and Windows x86_64 (experimental). Run `uname -m` to check your architecture. ReBlood uses the Blood CLI on PATH.

## Windows

Native Windows 10/11 x86-64 support is experimental. Install [Blood 0.0.30](https://github.com/anomalyco/blood/releases/tag/v0.0.30) on PATH and follow the [Windows toolchain guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/windows-bootstrap.md) for LLVM, Visual Studio C++ Build Tools and the Windows SDK. [Download reblood.exe](https://github.com/Chanzhaoyu/reblood/releases/latest/download/reblood.exe) into your project and run `.\reblood.exe` from PowerShell.

将 [reblood.exe](https://github.com/Chanzhaoyu/reblood/releases/latest/download/reblood.exe) 下载到 `package.blood` 所在目录，在 PowerShell 运行 `.\reblood.exe`。无需解压或配置 ReBlood 的 `PATH`。

### Build from source

To build your own executable, run these commands from the ReBlood repository root in an x64 developer PowerShell.

```powershell
blood pkg fetch
blood --frozen build --release -o reblood.exe
$reblood = (Resolve-Path .\reblood.exe).Path
Set-Location 'C:\projects\my-app'
& $reblood
```

Download `reblood-<version>-windows-x86_64.tar.gz` from [Releases](https://github.com/Chanzhaoyu/reblood/releases/latest), compare its `Get-FileHash` SHA-256 digest with `SHA256SUMS.txt` and extract it with `tar.exe -xzf`. Optionally put `reblood.exe` on PATH to use it across projects. Use forward slashes in relative paths and globs. Reload terminates the managed process tree immediately. Exit ReBlood before replacing or deleting the executable. The shell installer, `update` and `uninstall` commands below apply to macOS and Linux.

Windows 原生支持处于实验阶段。按上面的命令从源码构建，将示例路径换成应用目录。配置中的相对路径和匹配规则使用 `/`。重载时会直接终止受管进程树，应用没有收到 Unix 中断信号后的清理时间。更新或卸载前先退出所有实例，再替换或删除 `reblood.exe`。

## Homebrew

ReBlood 通过独立的 [Chanzhaoyu/homebrew-tap](https://github.com/Chanzhaoyu/homebrew-tap) 分发，直接运行安装命令即可。此前通过 `chanzhaoyu/renora` 安装的用户可先执行 `brew uninstall` 和 `brew untap chanzhaoyu/renora` 后切换。

| Platform | Install | Update | Uninstall |
| --- | --- | --- | --- |
| macOS | `brew install --cask chanzhaoyu/tap/reblood` | `brew upgrade --cask reblood` | `brew uninstall --cask reblood` |
| Linux | `brew install --formula chanzhaoyu/tap/reblood` | `brew upgrade --formula reblood` | `brew uninstall --formula reblood` |

Linux Homebrew needs GCC. On Ubuntu, install `build-essential` first.

## Shell

Install for the current user on macOS or Linux. 在 macOS 或 Linux 上安装到当前用户目录。

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

## Project / 当前项目

Run from the app directory. No changes to `package.blood` are needed.

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh -s -- --project
./bin/reblood
```

建议把 `/bin/reblood` 和 `/tmp/` 加到应用的 `.gitignore`。用户级安装省略 `-s -- --project`，默认路径为 `~/.local/bin/reblood`。卸载时删除对应的可执行文件。

## Releases / 发布包

[Download](https://github.com/Chanzhaoyu/reblood/releases/latest) the archive for your platform and `SHA256SUMS.txt`. Verify before extracting. For example, on an Apple Silicon Mac with v0.1.10:

```sh
archive=reblood-0.1.10-macos-arm64.tar.gz
awk -v f="$archive" '$2 == f' SHA256SUMS.txt | shasum -a 256 -c - &&
  tar -xzf "$archive" reblood &&
  ./reblood --version
```

也可先下载并检查发布附件中的 `install.sh`。支持 `--version X.Y.Z`、`--dir DIR` 和 `--sha256 HASH`。

## Source / 源码

Use Blood 0.0.30 and Clang 16+ for x86-64. For ARM64 on macOS or Linux, use Clang 18+ or Apple Clang 17+. Run the following from a ReBlood checkout.

```sh
sh install.sh --source
export PATH="$HOME/.local/bin:$PATH"
```

在应用目录执行 `sh /path/to/reblood/install.sh --source --project` 可安装到当前项目。

## Update / 更新

On macOS and Linux, `reblood update --check` reads the latest GitHub release checksum list and prints both versions. It exits with 0 after a successful check, including when an upgrade is available. It leaves Homebrew, binaries and project files untouched.

`reblood update` upgrades the executable you run. For standalone installs it verifies the archive checksum and executable version before replacing the file. For Homebrew installs it checks the prefix, fast-forwards only `chanzhaoyu/tap` with Git, disables automatic Homebrew refresh for the upgrade and verifies the installed version.

在 macOS 和 Linux 上，运行 `reblood update --check` 仅检查版本。项目内安装用 `./bin/reblood update --check`。如果 Tap 不在 `main` 分支、有本地改动或无法快进，升级会停止。请先检查 `brew --repository chanzhaoyu/tap` 输出的目录，保留需要的改动后重试。

项目安装用 `./bin/reblood update`。独立安装需对程序所在目录有写权限。要保留源码改动，请更新源码后重新编译。

## Uninstall / 卸载

Run `reblood uninstall` or `./bin/reblood uninstall` to remove the copy you launched. The command resolves symlinks and shows the target before asking for confirmation. Use `-y` or `--yes` to skip the prompt.

独立安装只删除当前程序的实际文件，手动创建的符号链接会保留。Homebrew 安装交给对应的 Cask 或 Formula 卸载。项目、配置文件和 Homebrew tap 均保留。
