# Linux 兼容性验证（Docker）

2026-12-29 在 Apple silicon Mac 上使用本机 Docker Desktop 验证 Linux arm64、x86_64。两个架构均通过最终脚本的完整检查、端到端测试、真实 inotify 队列溢出恢复、不可恢复监听读取错误注入、原生发布包安装演练和连续 100 次 HTTP 重启。2026-12-30 UTC，同样的检查与故障注入又分别在 GitHub 托管原生 Linux x86_64、Linux arm64 runner 通过。测试只使用临时容器与源码副本，未修改真实项目，未创建 GitHub Release。

## 环境

| 项目 | arm64 | x86_64 |
| --- | --- | --- |
| 主环境 | macOS 27.2.1 arm64，Docker Desktop 29.6.2 | 同左 |
| 容器 | `linux/arm64`，`uname -m` 为 `aarch64` | `linux/amd64`，`uname -m` 为 `x86_64` |
| 执行方式 | Apple silicon 上原生架构容器 | Docker Desktop 的 Rosetta 转译，进程可见 `/run/rosetta/rosetta` |
| 镜像 | Ubuntu 24.04，摘要 `sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09` | 同上 |
| 内核 | Linux 6.12.76-linuxkit | 同上 |
| 编译器 | Ubuntu Clang 18.1.3 | 同上 |
| Blood | 0.0.26，构建 `#be87d287`，来自固定官方归档 | 0.0.26，构建 `#9278c48e`，来自固定官方归档 |

x86_64 是运行真实 ELF x86_64 程序的转译环境，不等同于在实体 x86_64 主机上的测量。两个环境都只运行 Linux 容器内的本地回环 HTTP 测试，没有映射端口到宿主。

## 复现

在仓库根目录使用 Bash。容器必须启用 `--init` 或有其他 init 回收孤儿进程，原因见下文。Docker Desktop 的 x86_64 转译选项需可用。下列命令会下载软件包和 Blood 工具链，只在容器内写入，结束后可分别删除临时容器。

```sh
for arch in arm64 amd64; do
  name=reblood-linux-$arch
  docker run --init -d --name "$name" --platform "linux/$arch" \
    -v "$PWD":/src:ro ubuntu:24.04 sleep infinity
  docker exec "$name" bash -lc 'apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends bash ca-certificates curl git perl clang lld libc6-dev python3 procps lsof tar gzip xz-utils file'
  docker exec "$name" bash -lc 'set -e; mkdir -p /work/reblood /runner; tar -C /src --exclude=.git --exclude=.blood --exclude=dist --exclude=reblood -cf - . | tar -C /work/reblood -xf -; chmod -R u+w /work/reblood'
  docker exec "$name" bash -lc 'cd /work/reblood && RUNNER_TEMP=/runner GITHUB_PATH=/tmp/github_path bash scripts/setup-blood.sh'
  docker exec "$name" bash -lc 'cd /work/reblood; export PATH="$(cat /tmp/github_path):$PATH"; blood pkg fetch; bash scripts/check.sh'
  docker exec "$name" bash -lc 'cd /work/reblood; export PATH="$(cat /tmp/github_path):$PATH"; blood --frozen build --release -o /tmp/reblood-candidate; bash prototypes/run.sh /tmp/reblood-candidate --stress'
done
```

[setup-blood.sh](../scripts/setup-blood.sh) 按容器架构选择官方归档并核对固定 SHA-256，将隔离目录追加到临时 GITHUB_PATH，不修改宿主默认工具链。[check.sh](../scripts/check.sh) 在主机构建和端到端阶段共用，在 Linux 上还会调用 `prototypes/faults.sh`。可根据需要将最后一次压力命令放到后台记录输出。

## 发现与修复

| 观察 | 处理与结论 |
| --- | --- |
| arm64 全新容器的 `blood --frozen check` 报告缺少 `git.config` 等依赖的来源凭证。 | CI 补上明确的 `blood pkg fetch`，成功获取 3 个锁定依赖及凭证，再执行 frozen 检查和测试。实际 CI 脚本已修改并复验。 |
| x86_64 把成功产物替换成解释器缺失的脚本后，ReBlood 显示 `Application exited: code 127`，macOS 则显示 `Cannot start`。 | 两者都保留原始原因或退出码并等待修改。Linux 的启动包装方式允许进程随后以 127 退出，属于平台差异。测试现接受两种表现，仍验证下一次修改能恢复。产品避免重试的语义未变。 |
| 未启用 init 的 arm64 容器在强杀组长后，worker 成为 PID 1 下的 `<defunct>` 僵尸，组仍被内核识别。 | ReBlood 报 `Cannot confirm exit of group`，停止切换并退出，没有重复启动。标准主机 init 会回收孤儿。测试容器改用 `docker run --init` 后通过。普通 Docker 调试环境需启用 init，不能把无回收的容器当作完整 Linux 环境。 |

修复后 arm64 和 x86_64 均退出 0。旧版失败记录未混入最终通过日志。

## 完整检查结果

两个架构均运行 `scripts/check.sh`。固定依赖、`check`、`test`、`lint`、release 构建和最终 `check` 通过，6 个单元测试全部通过，lint 零发现。以下场景通过。

- 普通程序、初次编译失败、20 次连续保存合并，空串、引号、空格及 shell 元字符原样传参且不执行额外命令。
- 文件创建、修改、原子替换、改名、删除、新建或移入目录，嵌套忽略规则与否定，锁文件回写，`.env`，清单损坏恢复及改入口。
- `--test` 失败后修改测试自动重测且不启动应用。实际构建屏障期间保存只追加一批，过期产物不启动。失败可执行文件提示后修复可恢复。
- 多实例端口冲突不终止旧实例；组长异常退出后 worker 回收；切换中保存转最新版；切换中、测试中退出取消受管任务。
- 官方入口矩阵，以及真实 HTTP 的 A → B、编译失败保留 B、修复到 C、忽略 INT 强制回收、构建中退出、端口复用。
- Linux 真实内核 inotify 队列溢出后重扫并构建暂停期间保存的最新 B；受控的 inotify 读取失败返回非零、无新构建、回收服务并释放端口。详细步骤和结果见[监听故障注入](fault-injection.md)。

| 日志 | 内容 |
| --- | --- |
| [linux-arm64-check.txt](linux-arm64-check.txt) | Linux arm64 全量输出，含真实溢出与致命监听错误注入 |
| [linux-amd64-check.txt](linux-amd64-check.txt) | Linux x86_64 全量输出，含 Rosetta 环境与故障注入 |
| [stress-linux-arm64.txt](stress-linux-arm64.txt) | Linux arm64 每轮 HTTP 与资源采样 |
| [stress-linux-amd64.txt](stress-linux-amd64.txt) | Linux x86_64 每轮 HTTP 与资源采样 |

## 100 次 HTTP 重启

`prototypes/run.sh <候选路径> --stress` 先启动初始服务，再执行 100 次有效重启。每轮核对返回的版本和 PID、旧进程组消失、HTTP 端口保持不变。结束后正常退出并检查会话目录消失。

| 架构 | 端口 | 初始 PID / 最终 PID | 采样 RSS | 文件描述符 | 会话目录文件 | 失败 |
| --- | --- | --- | --- | --- | --- | --- |
| arm64 | 33433 | 3280 / 14409 | 初始 2412 KiB，之后各采样 2460 KiB | 始终 7 | 始终 1 | 0 |
| x86_64 | 33364 | 8217 / 19822 | 初始 6028 KiB，之后各采样 6088 KiB | 始终 16 | 始终 1 | 0 |

每 10 次采样，共 11 个采样点。RSS 变化在运行波动内，没有随重启次数增加。两个架构均无失败重试、端口占用或残留。采样间隔不覆盖毫秒级瞬时状态，不代表长时间浸泡结果。

## 发布包与安装验证

在各自架构的 Ubuntu 24.04 容器内，用固定 Blood 0.0.26 与最终 `scripts/package.sh` 分别构建独立归档。打包脚本只在 Linux 上使用 GNU tar 的所有者与 ACL 参数，不改写源码或共享缓存。下表摘要来自最终本机候选文件，任何后续重打包都可能生成新摘要。

| 架构 | 归档 | SHA-256 | 解包内二进制 |
| --- | --- | --- | --- |
| arm64 | `reblood-0.1.0-linux-arm64.tar.gz` | `4619d3084ee290bb24b250cd379de0b9b95a64dd41bc8926bd033274416d007d` | ELF aarch64 PIE，仅依赖 `libc.so.6` |
| x86_64 | `reblood-0.1.0-linux-x86_64.tar.gz` | `7b85321aae2c1f005101a3ffe1c2903aef4aa179b35573ac5fc0f34a53280aec` | ELF x86-64 PIE，仅依赖 `libc.so.6` |

每份归档的成员仅为普通文件 `reblood` 与 `LICENSE`，没有 `std-store`、Blood 工具链、其他架构程序或临时产物。两个环境都实际执行 `bash tests/install.sh /tmp/final-package`，回环服务器只提供本架构归档，覆盖全新安装、中文与空格路径升级、错误摘要、截断下载、404、错误版本或模拟不支持平台时保留旧版、逐字节核对和卸载。安装后的程序再次通过真实 HTTP A → B → 错误保留 B → C、INT 强杀、TERM 取消构建与端口复用。arm64 的 A/B/C PID 为 6635/6743/6863，x86_64 为 6722/6817/6927。完整安装输出摘要并入[发布演练](release/rehearsal.txt)。

`docs/linux-arm64-check.txt` 与 `docs/linux-amd64-check.txt` 已更新为最终脚本的完整输出，包含 `tests/release.sh` 和 Linux 故障注入。负向测试确认缺少平台、夹带额外运行时成员及安装脚本漂移都会被组合步骤拒绝。

## GitHub 托管 runner 复验

2026-12-30 UTC，公开仓库 [Chanzhaoyu/reblood](https://github.com/Chanzhaoyu/reblood) 的 [CI run 52644381018](https://github.com/Chanzhaoyu/reblood/actions/runs/52644381018) 在用户推送 `3a368cd` 后自动触发并成功结束。三个任务的完整检查、打包安装和结束步骤都通过。实际日志与每一步的链接见[托管 CI 首跑](hosted-ci.md)。

| Runner | 实际编译目标 | 关键结果 |
| --- | --- | --- |
| `ubuntu-24.04`，原生 x86_64 | `x86_64-pc-linux-gnu`，Blood `#9278c48e` | 6/6 单测，lint 零发现，完整检查与安装演练通过；真实溢出 A 5395 → B 5502，致命读取错误退出 1 并回收 A 5616、释放端口 |
| `ubuntu-24.04-arm` | `aarch64-unknown-linux-gnu`，Blood `#be87d287` | 6/6 单测，lint 零发现，完整检查与安装演练通过；真实溢出 A 5870 → B 5965，致命读取错误退出 1 并回收 A 6074、释放端口 |
| `macos-15` | `arm64-apple-darwin24.6.0`，Blood `#26b18274` | 6/6 单测，lint 零发现，完整检查、真实 HTTP 和安装演练通过；Linux 专用注入按设计跳过 |

GitHub `ubuntu-24.04` 是原生 x86_64 环境，因此 Linux x86_64 兼容性不再只依赖本机 Rosetta。此结果不能替代性能基准和长时间浸泡。标签触发、候选构件上传及下载、Release 和 Homebrew 尚未验证。

## 仍未验证的范围

- 本机 Docker 的 x86_64 结果来自 Rosetta。GitHub 托管原生 x86_64、arm64 runner 已通过同一检查，但没有做独立物理机性能测量、长时间稳定性或缓存命中率基准。
- 发布包只在 Ubuntu 24.04 和上述容器实测，动态链接系统的 `libc.so.6`，未承诺较旧发行版或 musl。
- `dist/` 只在本机用于待审批候选，未上传到 Release 或 Homebrew。远程安装仍未验证。
- macOS FSEvents 的强制丢事件注入、主动脱离受管进程组的守护进程和交互式标准输入仍是范围边界。此次故障注入没有改动产品核心 Blood 代码或发布归档摘要。
