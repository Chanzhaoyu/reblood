# Linux 监听故障注入

2026-12-29 在 Linux arm64、Linux x86_64 隔离环境验证内核事件队列溢出恢复与不可恢复的监听读取错误。产品实现仍是纯 Blood，仓库没有新增运行时依赖。只在本机测试，没有上传日志或发布。

## 可复现入口

`scripts/check.sh` 在 Linux 上自动执行 [prototypes/faults.sh](../prototypes/faults.sh)。单独复现时，在 Linux 源码根目录先准备真实候选程序。

```sh
blood --frozen build --release -o /tmp/reblood-fault-candidate
bash prototypes/faults.sh /tmp/reblood-fault-candidate
```

脚本要求 Linux、固定 Blood CLI、Bash、curl、Clang、Perl、ps 和 procps 提供的进程查询。它创建独立临时项目、回环端口和日志，每步有 30 秒期限，失败时清理受管进程组和临时目录。macOS 和其他平台不运行此脚本。

## 1. 真实 inotify 队列溢出

脚本启动 [HTTP 夹具](../prototypes/fixture)，确认 HTTP 返回 A 和进程号。它只向 ReBlood 监督进程发送 SIGSTOP，子服务继续独立响应 A。读取容器内核的 `/proc/sys/fs/inotify/max_queued_events`，本环境为 16384。随后在一个已有且被递归监听的 `flood/` 目录写入 `max_queued_events + 1024 = 17408` 个不同文件，每个文件写入并关闭。官方 `watch` 的 inotify 掩码包含创建、修改和关闭写入，每个文件产生多次事件。ReBlood 暂停期间没有消费者排空队列，因此真实内核队列溢出。

队列已满之后才把 `version.blood` 从 A 原子替换为 B。这个保存事件被内核丢弃，恢复不能依赖事件内容。脚本向 ReBlood 发送 SIGCONT 后等待以下可观察结果。

- ReBlood 输出 `Watch overflow. Rescanning and scheduling a fresh run.`。
- 重新扫描目录并调度构建，读取磁盘上最新的 B，而非丢失的事件。
- 同端口 HTTP 返回 `B <新 PID>`，原 A 进程组消失。
- SIGTERM 停止监督进程后，无受管构建或应用组残留，会话临时构建目录消失，端口可再次绑定。

这是由真实内核产生的 `IN_Q_OVERFLOW`，没有向 ReBlood 注入成功日志或替换构建工具。

| 架构 | 环境 | 队列上限 | 文件数 | 暂停期间 | 恢复结果 |
| --- | --- | ---: | ---: | --- | --- |
| Linux arm64 | Ubuntu 24.04 原生容器，Rosetta 未介入 | 16384 | 17408 | HTTP 仍为 A 8087 | B 8202，同端口 35232，PASS |
| Linux x86_64 | Ubuntu 24.04，Docker Desktop Rosetta，注入能力不等同于实体主机性能 | 16384 | 17408 | HTTP 仍为 A 7414 | B 7508，同端口 31319，PASS |

## 2. 不可恢复的 inotify 读取错误

无法靠正常文件操作可靠触发进程私有 inotify 描述符的永久读取失败。测试使用 [fault_read.c](../prototypes/fault_read.c) 编译一个仅存在于临时目录的 `LD_PRELOAD` 共享库。触发文件出现后，拦截器只让目标 inotify 描述符的 libc `read` 返回错误，其他文件描述符仍调用真实 `read`。这是受控的 libc 边界故障注入，实际执行了 ReBlood 的致命错误传播和清理路径，不等同于自然发生的磁盘故障。

脚本正常启动 HTTP A 后再创建触发文件，然后保存 B。实际结果为监控进程输出 `reblood: inotify read: Bad file descriptor` 并以退出码 1 结束。退出前只有一个 `build` 和一个 `started` 记录，没有尝试用失败监听创建新版。HTTP A 的应用组被回收，端口可再次绑定，会话临时产物被删除。

| 架构 | 环境 | HTTP A | 退出码 | 新构建/新进程 | 清理 |
| --- | --- | ---: | ---: | --- | --- |
| Linux arm64 | Ubuntu 24.04 原生容器 | 8319 | 1 | 0 / 0 | 应用组消失，端口释放，临时目录清理 |
| Linux x86_64 | Ubuntu 24.04，Rosetta | 7658 | 1 | 0 / 0 | 应用组消失，端口释放，临时目录清理 |

`fault_read.c` 只由故障测试用 Clang 编译到临时目录，不链接进 ReBlood，不属于安装包或发布资产。测试注入环境变量仅存在于该子进程及其可观察子代，不修改系统默认库。

## 日志与边界

最终脚本两架构独立复跑的原始输出见 [fault-injection.txt](fault-injection.txt)。最终 Linux 全量日志 [arm64](linux-arm64-check.txt) 和 [x86_64](linux-amd64-check.txt) 的末尾也包含故障脚本的实际 PASS 输出。Linux 产品归档仍只包含 `reblood` 与 `LICENSE`。

本轮没有对 macOS FSEvents 做强制丢事件或故障注入，也没有模拟内核之外的硬件故障。GitHub 托管 CI 于 2026-12-30 UTC 在原生 Linux x86_64 与 arm64 runner 又分别通过两个故障场景，实际日志摘要见[托管 CI 首跑](hosted-ci.md)。共享 runner 不提供独立硬件性能测量。此次验证没有更改 ReBlood 产品 Blood 源码或发布包摘要。
