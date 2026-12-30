# 发布 ReBlood

[发布工作流](../../.github/workflows/release.yml) 分为打包与公开发布两步。默认分支和目标标签都需要包含该工作流。

1. 确认 `package.blood` 和 `reblood --version` 的版本相同。推送对应的 `vX.Y.Z` 标签后，CI 在三个原生平台构建并执行安装演练，只生成候选附件。
2. 检查 Actions 工件。共六个文件，包括 macOS arm64、Linux arm64、Linux x86_64 三份归档，以及绑定当前版本的 `install.sh`、Homebrew 配方 `reblood.rb` 和 `SHA256SUMS.txt`。
3. 确定公开发布后，用下面的命令在同一个远程标签上启动发布。该操作重新运行测试和打包，发布本次构建的附件。版本号以实际标签为准。

```sh
gh workflow run release.yml --ref v0.1.0 -f publish=true
```

发布任务使用 `contents: write` 创建 GitHub Release。若它是最新版，工作流还会把 Linux Formula 和 macOS Cask 提交到默认分支的 `Formula/reblood.rb` 和 `Casks/reblood.rb`。配方中的三组 SHA-256 均来自本次归档。本仓库直接用作 Homebrew tap，安装命令见[安装说明](../install.md)。

如果默认分支禁止直接提交，Release 可能已经公开。请核对发布状态，从该 Release 下载配方和清单，校验后用 `sh scripts/homebrew-cask.sh Formula/reblood.rb >Casks/reblood.rb` 同步 Cask，通过 PR 合入这两个文件，无需重复发布。首次发布后应在干净环境验证 README 中的安装命令。

---

## 历史记录 · 2026-12-29 本机演练

下面保留早期五文件布局的原始记录。旧摘要、安装命令和审批步骤仅适用于当时的演练。

2026-12-29 本地生成并验证候选版本 `0.1.0`。用户随后创建公开仓库 `Chanzhaoyu/reblood` 并推送两个已有提交；Codex 没有执行该推送。2026-12-30 UTC，GitHub 托管 CI 在推送提交 `3a368cd` 上三平台全部通过，见[托管 CI 首跑](../hosted-ci.md)。没有创建 Git tag、GitHub Release 或 Homebrew tap，没有对外评论或发帖。以下摘要仅对应本机候选资产，重新构建、重新签名或更改许可证年份都会改变摘要。

## 结果

三份归档分别在对应架构环境内构建。每份只包含一个本机架构的 `reblood` 可执行文件和 `LICENSE`。归档没有通用二进制、其他平台程序、Blood 工具链、`std-store`、库运行时、构建缓存或临时输出。`dist/` 是生成目录并已由 Git 忽略，不进入提交。当前工作区的最终候选清单位于被忽略的 `dist/`，由下表五个文件组成。

| 文件 | 字节 | SHA-256 |
| --- | ---: | --- |
| `reblood-0.1.0-macos-arm64.tar.gz` | 403757 | `0eac17bac8bd387227c5ea3a4a2fb8c36ceb9a104b5e2c78f9cb3a00310cee71` |
| `reblood-0.1.0-linux-arm64.tar.gz` | 463340 | `4619d3084ee290bb24b250cd379de0b9b95a64dd41bc8926bd033274416d007d` |
| `reblood-0.1.0-linux-x86_64.tar.gz` | 480648 | `7b85321aae2c1f005101a3ffe1c2903aef4aa179b35573ac5fc0f34a53280aec` |
| `install.sh` | 3774 | `92f7fe9f7adab2dae647841c2dd2f43a109bc7db87afbf9cf4a1fa814db8a470` |
| `SHA256SUMS.txt` | 375 | 包含上述四个相对路径条目的组合清单 |

| 原生目标 | 构建环境 | 归档内二进制核查 |
| --- | --- | --- |
| macOS arm64 | macOS 27.2.1 arm64，Apple Clang 21，官方 Blood 0.0.26 | Mach-O 64-bit executable arm64，`otool` 仅列出系统 `libSystem`，最低部署标记 15.0；链接器临时签名，未做 Developer ID 签名或公证，未验证浏览器下载和 Gatekeeper。 |
| Linux arm64 | Ubuntu 24.04 的 `linux/arm64` 原生容器，Clang 18.1.3，Blood 0.0.26 `#be87d287` | ELF 64-bit LSB PIE、ARM aarch64，解释器 `/lib/ld-linux-aarch64.so.1`，`readelf` 只列 `libc.so.6`。 |
| Linux x86_64 | Ubuntu 24.04 的 `linux/amd64` 容器，经 Docker Desktop Rosetta 转译，Clang 18.1.3，Blood 0.0.26 `#9278c48e` | ELF 64-bit LSB PIE、x86-64，解释器 `/lib64/ld-linux-x86-64.so.2`，`readelf` 只列 `libc.so.6`。 |

ELF 依赖 Ubuntu 24.04 的系统 `libc`，归档不携带 `libc`。本轮只在这些环境实测，不能据此承诺任意旧版 Linux 发行版。x86_64 使用 Rosetta，不等同于实体 x86_64 主机的性能与兼容性证据。归档条目使用规范化的所有者和权限；Linux 归档仅使用 GNU tar 的原生所有者参数，macOS 归档使用 BSD tar 参数。归档时间戳不作为可复现构建证明。

`LICENSE` 当前署名为 `Copyright (c) 2026 ChenZhaoYu`。本轮保留了工作区中已有的署名，没有另造版权主体。对外发布前仍应确认该署名与公开仓库身份一致，并决定 macOS 签名、公证和最终版本号。当前文件只是待批准的本地候选包。

## 复现

在源码根目录运行。需要 Bash、固定版本 Blood、Clang、系统归档和校验工具、curl、ps。Python 3 仅用于测试时提供本机 HTTP 服务。下列命令会临时构建程序并写入被忽略的生成目录；若目标目录已存在，打包脚本会拒绝覆盖。

```sh
bash scripts/check.sh
bash scripts/package.sh v0.1.0 dist
(cd dist && shasum -a 256 -c SHA256SUMS.txt)
bash tests/install.sh "$PWD/dist"
```

Linux 上把 `shasum -a 256` 换成 `sha256sum`。`scripts/package.sh` 只接受正式版本字符串和新的输出目录，不创建标签。它要求目标平台为本机已验证目标之一，核对 `package.blood` 和可执行文件版本，使用 `blood --frozen build --release`，然后只将 `reblood` 与 `LICENSE` 放进本平台归档。Linux 归档在 Linux 环境生成，macOS 归档在 macOS 环境生成。工作流在三个原生 runner 上分别构建，再于独立任务中合并。

`bash tests/install.sh` 不带参数时重新打包到临时目录，传入目录则验证该目录。它在结束前清理临时 HTTP 服务、安装目录、旧版二进制和暂存目录。`bash tests/release.sh` 额外证明缺少任一平台、安装脚本与源码不一致、归档夹带运行时时都会被拒绝。

[安装脚本](../../install.sh) 接受必填版本、可选安装目录和固定摘要。线上模式必须显式提供 `--repo OWNER/REPO`，不默认信任仓库。回环测试模式使用 `--local-port`，连接 127.0.0.1，禁用代理，不跟随跳转，两种来源互斥。脚本根据 `uname -s` 与 `uname -m` 只选择当前主机的一种归档，兼容 Linux 的 `uname -m` 命名差异。校验优先用 `sha256sum`，没有时用 `shasum`。在目标目录的私有暂存目录内核对清单、固定摘要、归档摘要和候选 `--version`，随后同文件系统替换。失败时清理暂存并保留旧版。脚本只取出名为 `reblood` 的文件，不会把归档其余内容安装到用户目录。它会执行候选程序核验版本，只能用于可信来源。

Linux 构建及安装的容器步骤见 [Linux 报告](../linux.md)。测试环境的 Docker init 用于回收已脱离父进程的孤儿，属于测试容器条件。

## 实跑记录

| 检查 | 结果 |
| --- | --- |
| 最终 [CI 主脚本](../../scripts/check.sh) | 在 macOS arm64、Linux arm64、Linux x86_64 都退出 0。每个平台 frozen 检查、6 个单测、lint 零发现、release 构建、普通程序与调度/生命周期端到端、官方入口矩阵、真实 HTTP、Linux 故障注入和再次 frozen 检查通过。故障注入用真实内核队列溢出验证重扫恢复，并用测试专用读取拦截验证致命监听错误回收。最终日志见 [macOS 验收](../1b.md)、[Linux arm64](../linux-arm64-check.txt)、[Linux x86_64](../linux-amd64-check.txt)及[本轮摘要](rehearsal.txt)。 |
| [工具链安装](../../scripts/setup-blood.sh) | 三个环境都在独立临时目录下载并校验固定官方归档，Linux 使用 `sha256sum`、macOS 使用 `shasum`。未修改系统默认版本。 |
| [归档构建](../../scripts/package.sh) | 分别在 macOS arm64、Linux arm64、Linux x86_64 实际生成上表归档并退出 0。三者成员列表都恰为 `reblood`、`LICENSE`。 |
| [组合验证](../../scripts/assemble-release.sh) | 三份归档和安装脚本合并后逐项通过 SHA-256，生成含四个条目的相对路径清单。负向测试拒绝缺平台、夹带额外运行时文件、安装脚本漂移。 |
| [安装演练](../../tests/install.sh) | 在三个原生环境对最终目录分别执行。全新安装、默认 HOME 路径、中文和空格路径升级、字节一致、旧版保留、最终卸载全通过。旧版是临时源码构建的 0.0.0 夹具，从未作为发行版。 |
| 失败时保留旧版 | 三个环境均核对 HTTP 404、响应截断、错误固定摘要、损坏归档、重复/畸形/缺少摘要、正确摘要但版本错误的程序、模拟 Darwin riscv64 与 Linux riscv64。每次检查旧版字节、可执行权限和无残留暂存。 |
| 安装后运行 | 三个最终包均通过。下表为安装后二进制在真实回环 HTTP 中的版本与进程身份；每次语法错误期间 B 的 PID 和响应不变，INT 强杀及退出清理后端口可复用。 |
| 监听故障注入 | Linux arm64、x86_64 的内核队列上限均为 16384。暂停监督进程并写入 17408 个文件后，两架构恢复磁盘最新 B、替换旧 PID、回收并释放端口。受控 inotify 读取失败两架构都以退出码 1 明确报错，没有新构建或新进程，服务组和临时目录均清理。详见[故障注入报告](../fault-injection.md)。 |
| 重复回收复核 | 新构建候选连续 10 次 `prototypes/run.sh` 全通过，20 次强制回收全部对应故意忽略 INT 的 C 夹具，没有复现正常 A/B 超时。见[1B 复核](../1b.md#重复回收复核)。 |
| 静态检查 | 最终脚本通过 actionlint、ShellCheck、`bash -n` 和 Ruby 语法检查；工具版本和输出摘要见[脱敏记录](rehearsal.txt)。 |
| [GitHub 托管 CI](https://github.com/Chanzhaoyu/reblood/actions/runs/52644381018) | 推送 `3a368cd` 自动触发，2026-12-30 UTC 全部成功。原生 Linux x86_64、Linux arm64、macOS arm64 各自完成固定工具链安装、完整 check、故障注入（Linux）和本平台归档安装演练。这是共享 runner 的兼容性证据，不是物理机性能基准。 |

| 安装演练环境 | A | B 与错误期间保留值 | 修复后 C | 退出验证 |
| --- | --- | --- | --- | --- |
| macOS arm64 | 54515 | 54632 | 54798 | INT 强制回收、TERM 取消构建、最终 TERM，临时目录清空 |
| Linux arm64 | 6635 | 6743 | 6863 | INT 强制回收、TERM 取消构建、最终 TERM，临时目录清空 |
| Linux x86_64（Rosetta） | 6722 | 6817 | 6927 | INT 强制回收、TERM 取消构建、最终 TERM，临时目录清空 |

## 线上流程设计

[CI](../../.github/workflows/ci.yml) 用于分支推送、PR、手动调用及标签流程复用，三个 runner 为 `macos-15`、`ubuntu-24.04`、`ubuntu-24.04-arm`。Actions 固定到提交 SHA。各 runner 先安装隔离工具链，执行完整 `scripts/check.sh`，再运行 `tests/install.sh` 构建并验证本平台归档。runner 架构与定点版本依据 [GitHub runner 清单](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) 和 [Blood v0.0.26 发行记录](https://github.com/anomalyco/blood/releases/tag/v0.0.26)，核对日期为 2026-12-29。[首轮托管 CI](https://github.com/Chanzhaoyu/reblood/actions/runs/52644381018) 已于 2026-12-30 UTC 成功，三平台网络、固定工具链下载、缓存状态、调度时限和安装演练均有实际结果。`ubuntu-24.04` 的原生 x86_64 结果补足了本机 Rosetta 的验证边界。

[标签工作流](../../.github/workflows/release.yml) 尚未实际触发。它在 v 开头的标签上调用完整 CI。通过后三个矩阵任务分别在各自架构的原生 runner 核对版本和平台、构建本平台归档并测试同一包，上传独立 Actions 构件，每个构件只含本平台的归档、安装脚本和本平台核对清单。最后的 `ubuntu-24.04` 任务下载三份构件，拒绝缺少任一平台或夹带额外内容的归档，重新生成组合 `SHA256SUMS.txt`，上传候选资产供人工审核。没有通用可执行文件，也没有把其他架构或 Blood 运行时合并进归档。工作流只有 `contents: read`，不调用发布 API。静态检查与普通分支 CI 成功都不能证明标签工作流会成功。

## 发布前的审批顺序

1. 确认公开仓库身份、版权署名 ChenZhaoYu、最终版本和是否公开。决定 macOS 签名、公证及 Linux 最低发行版政策，必要时调整文档后重新生成三份包与摘要，重跑全套检查和安装演练。
2. 仓库已公开，`3a368cd` 托管基础 CI 已成功。后续把新的本地文档提交推送前仍需单独批准，不绕过逐项审批。
3. 展示拟用标签、确切提交、`release.yml` 触发影响与五个预期附件。获批后才创建并推送标签。核验下载的 Actions 工件、目标架构、版本、摘要和验签策略，不使用本机演练摘要代替托管构建产物。
4. 展示[Release 正文](notes.md)、标签以及五份最终发布附件。先取得创建线上草稿的许可，再在 GitHub Releases 选择既有标签并上传。核对草稿后单独取得公开发布许可。发布后再验证真实下载、校验和升级。
5. 逐项审阅[配方模板](reblood.rb.in)、[推广与收录文案](outreach.md)和[安装草稿](../install-draft.md)。创建 tap、设置 topic、提交目录、提 PR 和发布 Discord 分别审批。渠道仅在在线实测后加入正式 README。
