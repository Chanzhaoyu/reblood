# GitHub 托管 CI 首跑

2026-12-30 UTC 通过 GitHub CLI 读取公开仓库 [Chanzhaoyu/reblood](https://github.com/Chanzhaoyu/reblood) 的实际运行结果。仓库由用户创建并推送，不是本机推演或模拟输出。

## 运行身份

| 项目 | 值 |
| --- | --- |
| Workflow | [CI, run 52644381018](https://github.com/Chanzhaoyu/reblood/actions/runs/52644381018) |
| 事件 | `push` 到 `main` |
| 提交 | `3a368cdc1f4e9681f5a83e8f02e5ae54d63a3324` |
| 仓库可见性 | Public，非 Fork |
| 开始 | `2026-12-30T00:17:26Z` |
| 结束 | `2026-12-30T00:18:53Z` |
| 总结 | `success`，三个任务全部通过 |

## 三平台实跑

三个任务中的 checkout、隔离安装固定 Blood、完整 `scripts/check.sh`、本平台 `tests/install.sh` 和结束步骤都成功。原始日志由 `gh run view 52644381018 --job ID --log` 读取。

| Runner | 任务链接 | 实际工具链与目标 | 完整检查关键结果 | 安装演练 |
| --- | --- | --- | --- | --- |
| `ubuntu-24.04` | [job 162913823009](https://github.com/Chanzhaoyu/reblood/actions/runs/52644381018/job/162913823009) | Blood 0.0.26 `#9278c48e`，Clang 输出 `Target: x86_64-pc-linux-gnu` | 普通检查与端到端通过；真实溢出 A 5395 → B 5502；受控致命监听错误使 A 5616 结束，工具退出 1、无新构建、释放端口 55036 | 全新安装卸载、所有失败保留旧版、中文空格路径升级逐字节一致、安装后 HTTP 和最终卸载通过 |
| `ubuntu-24.04-arm` | [job 162913823324](https://github.com/Chanzhaoyu/reblood/actions/runs/52644381018/job/162913823324) | Blood 0.0.26 `#be87d287`，Clang 输出 `Target: aarch64-unknown-linux-gnu` | 普通检查与端到端通过；真实溢出 A 5870 → B 5965；受控致命监听错误使 A 6074 结束，工具退出 1、无新构建、释放端口 52708 | 同一整套安装、失败保留、升级、HTTP 重载和卸载通过 |
| `macos-15` | [job 162913823407](https://github.com/Chanzhaoyu/reblood/actions/runs/52644381018/job/162913823407) | Blood 0.0.26 `#26b18274`，Clang 输出 `Target: arm64-apple-darwin24.6.0` | frozen 检查、6 个单测、lint、构建、普通与生命周期端到端、真实 HTTP 和最终检查通过；Linux 专用故障注入按设计跳过 | 全新安装卸载、所有失败保留旧版、中文空格路径升级逐字节一致、安装后 HTTP 和最终卸载通过 |

两次 Linux 故障输出都包含内核队列上限 16384、写入 17408 个文件后的重扫恢复，以及 `reblood: inotify read: Bad file descriptor` 后退出 1 并清理。托管 `ubuntu-24.04` 是 GitHub 提供的原生 x86_64 环境，本次结果使 Linux x86_64 兼容性不再只依赖本机 Docker Desktop Rosetta 转译。它仍是共享托管虚拟机，不能替代性能基准或长时间稳定性测试。托管 `macos-15` 是独立的 macOS 15 arm64 环境，补充了本机 macOS 27.2.1 的结果。

## 已验证与未验证

- 已实际验证：公开仓库可见性、GitHub Actions 对固定提交的自动触发、三平台 runner 可用性、固定工具链下载与摘要、锁文件来源获取、完整检查、Linux 故障注入、本平台打包与安装演练。
- 尚未验证：tag 触发 `release.yml`、候选 Actions 构件的下载与内容、GitHub Release 上传、通过公网 Release URL 的安装脚本、Homebrew tap、签名和公证。它们需要后续分别授权，不能由这次 CI 成功推定。
- GitHub API 和日志是运行时的权威证据。run 的保留受 GitHub 策略控制，本文件只保留核验摘要。
