# 发布 ReBlood

**推送 `vX.Y.Z` 标签即可触发自动打包和公开发布。** 具体命令见[发布清单](CHECKLIST.md)。单独推送 `main` 只会运行常规 CI。

[发布工作流](../../.github/workflows/release.yml) 监听 `v*` 标签。[打包脚本](../../scripts/package.sh) 只接受 `vX.Y.Z` 格式的稳定版标签，版本号必须与 `package.blood` 的 `version` 和编译出的 `reblood --version` 一致。

## 一次运行完成发布

| 任务 | 执行内容 |
| --- | --- |
| `package` | Linux 的 `linux-x86_64` 和 `linux-arm64` 分别在对应平台执行完整检查、构建并验证安装包。`macos-arm64` 在 Ubuntu x86_64 上使用固定版本的官方 Blood 和 Zig 交叉构建，校验 Mach-O 架构、最低系统版本、归档内容与校验值。 |
| `windows` | 在 Windows x86-64 上使用固定版本的 Blood 构建 `reblood.exe`，解包后验证编译失败保留旧进程及后续热重载。 |
| `assemble` | 校验四个归档的内容和安装脚本，生成 Homebrew Formula 与统一的 SHA-256 校验清单。 |
| `publish` | 下载本次运行的汇总产物，复核 SHA-256 和 Formula 的 Ruby 语法，自动生成发布说明并创建公开的 GitHub Release。 |

`publish` 使用 `contents: write` 权限上传八个附件，包括从 Windows 归档提取的 `reblood.exe`、四个 `reblood-<version>-<host>.tar.gz`、固定到该版本的 `install.sh`、`reblood.rb` 和 `SHA256SUMS.txt`。Actions 中的 `reblood-vX.Y.Z-candidates` 是传给 `publish` 的中间产物，无需手动确认或再次触发工作流。

## Homebrew 同步

`publish` 使用触发发布的标签所指向的提交生成 Cask。创建 Release 后，`publish` 会检查该标签是否为 GitHub 的最新版（`releases/latest`）。仅当它是最新版且已配置仓库密钥 `HOMEBREW_TAP_TOKEN` 时，工作流才会向独立仓库 [Chanzhaoyu/homebrew-tap](https://github.com/Chanzhaoyu/homebrew-tap) 推送以下文件。令牌需要该仓库的 `Contents: Read and write` 权限。

- `Formula/reblood.rb` 使用发布附件中的 Formula，供 Linux 安装。
- `Casks/reblood.rb` 由 [homebrew-cask.sh](../../scripts/homebrew-cask.sh) 根据同一份 Formula 生成，供 macOS 安装。

缺少令牌时，工作流会发出警告并跳过同步。若推送失败，已创建的 Release 仍然公开。此时按[发布清单](CHECKLIST.md)补同步 tap 即可。用户安装命令见[安装说明](../install.md)。

## macOS 交叉构建

GitHub 的 macOS ARM64 标准 runner 可能长时间排队。发布工作流改用 Ubuntu x86_64 runner，通过 [setup-zig.sh](../../scripts/setup-zig.sh) 安装固定校验值的 Zig 0.17.1，再由 [package-macos-cross.sh](../../scripts/package-macos-cross.sh) 调用官方 Blood 的 `aarch64-apple-darwin` 目标生成归档。产物保持 macOS 15.0 最低版本、Apple Silicon arm64 架构和原有文件名。

CI 每次在 Ubuntu x86_64 上演练同一打包脚本。发布前仍建议在 Apple Silicon Mac 上运行 [tests/install.sh](../../tests/install.sh) 或对下载的归档执行 smoke test，以验证实际运行行为。
