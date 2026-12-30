# 远程安装草稿（历史记录）

当前安装方式见[安装说明](install.md)，发布步骤见[发布流程](release/README.md)。

**未发布，禁止直接照抄执行。** 以下是未来 README 的候选内容。OWNER、REPO、tap 名称尚未确定，本轮摘要只对应本地候选包。本机已验证三种原生归档、安装脚本、失败保留旧版和回环 HTTP 下载，未验证 GitHub 和 Homebrew 在线安装。当前可用方式见[从源码安装](install.md)。

## GitHub Releases 候选步骤

目标版本暂定 v0.1.0，支持 macOS arm64、Linux arm64 和 Linux x86_64。安装脚本用 `uname -s` 和 `uname -m` 只选择一种原生归档，不下载其他平台文件。

| 平台 | 唯一匹配的归档 | 安装包内的程序 |
| --- | --- | --- |
| macOS arm64 | `reblood-0.1.0-macos-arm64.tar.gz` | Mach-O arm64 |
| Linux arm64 | `reblood-0.1.0-linux-arm64.tar.gz` | ELF aarch64 |
| Linux x86_64 | `reblood-0.1.0-linux-x86_64.tar.gz` | ELF x86-64 |

准备空目录，从已核实的发布者取得安装脚本、组合校验清单和目标平台归档的可信摘要。下列远程地址是将来发布后的候选布局，不是当前可用下载。

```text
base="https://github.com/OWNER/REPO/releases/download/v0.1.0"
curl -fsSL "$base/SHA256SUMS.txt" -o SHA256SUMS.txt
curl -fsSL "$base/install.sh" -o install.sh
```

再只下载目标平台的归档。组合清单包含三份归档和安装脚本。只下载一份归档时，对整张清单直接运行校验会因其他文件不存在而返回非零。应仅核验与目标归档唯一匹配的条目，不要为此下载不需要的平台。脚本安装会自动取出匹配条目再核对。来源和摘要未获可信渠道确认时不要执行。同源校验清单能发现字节损坏，不能单独证明发布者身份。

- 手动安装时，将目标归档解压到空目录，应只看到 `reblood` 和 `LICENSE`。按正式 README 的本机安装方式复制二进制文件。
- 脚本安装时，先审阅下载的脚本和版本，再输入从可信渠道取得的正式归档摘要。脚本会重新下载清单和归档，核对固定摘要，并验证候选程序版本。

```text
sh install.sh --repo OWNER/REPO --version 0.1.0 --dir "$HOME/.local/bin" --sha256 FINAL_NATIVE_ARCHIVE_SHA256
"$HOME/.local/bin/reblood" --version
```

停止所有试用会话后，仅移除自己安装的文件。

```text
unlink "$HOME/.local/bin/reblood"
```

最终摘要必须由冻结的发布提交和实际发布的资产产生。本轮候选包的摘要记录在[发布演练](release/README.md)，不代替远程资产的校验。

## Homebrew 候选步骤

以下示例假设已获批并创建 OWNER/homebrew-tap，且已将[配方模板](release/reblood.rb.in)填入正式仓库、版本和摘要。当前模板只覆盖已验证的 macOS arm64。

```text
brew install OWNER/tap/reblood
brew test OWNER/tap/reblood
brew upgrade OWNER/tap/reblood
brew uninstall OWNER/tap/reblood
```

等各渠道分别获得授权并完成在线验证后，再将对应命令移入正式 README。升级需有两个实际版本。目标项目仍需要官方 Blood CLI 和原生构建依赖。
