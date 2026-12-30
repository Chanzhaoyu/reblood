# ReBlood

[English](README.md) · 简体中文

ReBlood 在保存源码后自动重建并重启 [Blood](https://blood-lang.org/) 原生程序，编译失败时保留正在运行的旧进程。

**非官方项目，处于早期开发阶段。** 适合本地 HTTP 服务、后台任务和非交互式命令行程序。沿用官方编译器，无需修改业务代码、添加应用依赖或生成配置文件。

![语法错误期间 B 仍由 PID 50883 响应，修复后 C 接管同一端口。](docs/assets/demo.gif)

左侧是实录的终端输出，右侧是 HTTP 返回的版本和进程号。写错代码后，**B 仍由 PID 50883 响应**。修复后，C 在同一端口接管请求。[查看文字记录](docs/assets/demo.txt)或[复现实验](#复现实验)。

## 30 秒上手

如果已经把 ReBlood 加入 PATH，进入应用的 `package.blood` 所在目录，确认所需端口空闲。首次使用请先[从源码安装](#从源码安装)。

```sh
reblood
```

1. 看到 `started` 和进程号后，通过应用日志或实际接口确认服务就绪。
2. 保存源码。末次修改 200 毫秒后，ReBlood 开始构建，旧程序继续运行。
3. 如果编译失败，修复后再次保存。构建成功后，新程序会接替旧程序。
4. 按 **Ctrl-C** 结束会话。ReBlood 会清理受管进程和临时产物。

短命令执行完毕后，ReBlood 会显示退出状态，等待下次修改。每次重跑都可能重复写入数据等业务操作。

## 从源码安装

当前源码的版本号为 `0.1.0`，尚未发布预编译包或包管理器安装渠道。macOS arm64、Linux arm64 和 Linux x86_64 的本机发布候选包已通过打包和安装演练，详见[发布演练记录](docs/release/README.md)；远程安装仍未验证。

| 用途 | 依赖 |
| --- | --- |
| 运行已有的 ReBlood 二进制文件 | 操作系统和 CPU 架构匹配即可。查看帮助和版本无需 Blood 项目或额外的语言运行时。 |
| 构建或测试目标项目 | PATH 中的官方 `blood` CLI、目标项目选用的工具链、原生构建工具及项目依赖。ReBlood 从当前目录调用 Blood，沿用项目的工作区和环境选择。 |
| 从源码构建 ReBlood | [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26)、Clang 16 或更高版本。首次构建需能获取锁定的官方包。版本固定只适用于 ReBlood 自身。 |

**已验证** macOS 27.2.1 arm64（Blood 0.0.26、Apple Clang 21），以及 Docker Desktop 29.6.2 中 Ubuntu 24.04 的 Linux arm64、x86_64（Blood 0.0.26、Clang 18.1.3）。本机 x86_64 容器通过 Rosetta 转译运行于 Apple silicon。同一套检查随后在 [GitHub 托管 CI](docs/hosted-ci.md) 的原生 Linux x86_64、Linux arm64 和 macOS arm64 runner 上通过。[macOS 本机验收](docs/1b.md) · [Linux 验证](docs/linux.md) · [macOS 100 次重启记录](docs/stress-macos-arm64.txt)

在 ReBlood 源码根目录执行以下命令。

```sh
blood build -o ./reblood
./reblood --version
```

如果不想安装，可在目标项目中通过绝对路径运行生成的文件。安装到当前用户目录前，请确认目标位置没有需要保留的同名文件。

```sh
mkdir -p "$HOME/.local/bin"
install -m 755 ./reblood "$HOME/.local/bin/reblood"
export PATH="$HOME/.local/bin:$PATH"
reblood --version
reblood --help
```

这次 PATH 修改只在当前终端会话生效。如需长期生效，把上面的 export 行加入 shell 启动文件。

卸载时，先退出 ReBlood，再删除安装的文件。如果之前专为 ReBlood 添加了 PATH 配置，也可移除那一行。

```sh
unlink "$HOME/.local/bin/reblood"
```

## 运行程序或测试

以下示例每次运行一条。请将 `demo.main` 和应用参数替换为项目的实际值。第一条示例假设应用支持指定端口。

```sh
reblood --entry demo.main -- --port 8080
```

```sh
reblood --delay 300ms --ignore 'generated/**' --ignore 'tmp/**' --verbose --no-color
```

```sh
reblood --test
```

| 选项 | 行为 |
| --- | --- |
| 无参数 | 先建立监听，再以开发模式构建清单中的默认入口并启动程序。 |
| `--entry NAME` | 指定完整入口名，例如 `demo.main`。 |
| `--delay TIME` | 非负整数加 `ms` 或 `s`，默认 `200ms`。设为 `0ms` 时取消等待，任务仍串行。 |
| `--ignore GLOB` | 按监听根目录的相对路径排除文件，可重复。请用引号包裹模式，防止 shell 提前展开。 |
| `-- ARGS...` | 将其后的参数逐项原样传给应用，保留空字符串。 |
| `--test` | 启动时立即运行 `blood test`，文件变化后重测。失败后继续监听，不启动应用。不能与 `--entry` 或 `--` 同用。 |
| `--verbose` | 输出触发原因和构建或测试耗时。 |
| `--no-color` | 使用纯文本诊断。设置了 `NO_COLOR` 或标准错误流被重定向时，也会要求编译器关闭颜色。应用自行控制颜色。 |
| `--help`、`--version` | 显示帮助或版本后退出，不触发构建。 |

### 哪些修改会触发任务

ReBlood 从启动目录递归监听，包括新建子目录，跳过目录符号链接。以下规则按优先级排列。

1. 排除 `.git/`、`.blood/` 和 ReBlood 会话目录。
2. 应用用户指定的排除规则。`generated/**` 匹配根目录下的 generated 目录内容，`**/*.blood` 匹配任意深度的 Blood 文件。
3. 根目录的 `package.blood`、`package.lock` 和 `.env` 即使被 Git 忽略也会触发任务。锁文件内容不变时，回写不会触发。
4. 逐层应用 `.gitignore`，支持 `!` 否定规则。下次文件事件发生时读取最新规则。单独修改忽略文件不会触发重建。
5. 监听其他 `.blood` 文件。只有测试模式会响应 `*_tests.blood`、`*_spec.blood` 和 `tests.blood`。修改内联测试仍算作修改源码。

过滤规则只决定何时运行任务。哪些文件参与编译仍由 Blood 决定。ReBlood 不读取或注入 `.env` 的值。应用若自行读取文件，重启后能看到新值。只依赖父进程环境变量的程序需要先更新父进程环境。

### 重启时会发生什么

同一时间只运行一个构建或测试任务。任务期间的修改合并成一个待处理批次，过期产物会被丢弃。构建成功并确认产物可执行后，ReBlood 向旧进程组发送 SIGINT。组长最多有两秒退出时间。随后 ReBlood 强制清理残余组员，确认进程组已消失才启动新版。

应用继承工作目录、环境、标准输出和标准错误流，不支持交互式标准输入。Ctrl-C 和 SIGTERM 会取消待执行任务。ReBlood 保留 Blood 的共享缓存。主动脱离受管进程组的进程可能在会话结束后继续运行。

**重启会丢失内存状态，请求可能短暂中断。** 如果新版启动失败，ReBlood 会等待下次修改，无法恢复已退出的旧版。这里的 Live Reload 指自动重建并重启进程，不包含浏览器刷新、进程内热替换或生产进程守护。

## 工具比较

| 工具 | 保存后的行为 |
| --- | --- |
| ReBlood | 先独立构建 Blood 程序，成功后才停止旧应用。入口选择和测试交给官方 CLI。 |
| [Air](https://github.com/air-verse/air/blob/master/runner/config.go) | 默认面向 Go。用于 Blood 时需要配置构建命令、可执行文件和扩展名，构建失败时的处理方式可配置。 |
| [Watchexec](https://github.com/watchexec/watchexec/blob/main/doc/watchexec.1.md) | 可以监听并运行任意命令。重启模式先停旧命令，要在构建失败时保留旧服务，需要另行协调。 |
| [Blood 0.0.26](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/watch) | 官方监听库提供文件事件，动态库热替换需要配套宿主。另有 [CLI 监听提案](https://github.com/anomalyco/blood/issues/2531)。 |

## 排障

| 现象 | 建议 |
| --- | --- |
| 找不到 CLI 或构建工具 | 检查 PATH 和目标项目固定的工具链版本，在包目录运行 `blood build --dev` 查看原始诊断。 |
| 缺少入口或无法判断入口 | 进入工作区成员目录，或在工作区根目录传入 `--entry`。Blood 0.0.26 即使只有一个 main 函数，也需要清单入口或显式名称。 |
| 保存后没有重启 | 使用 `--verbose`，核对监听根目录、忽略规则和测试文件名。如果监听中断，检查目录权限和文件描述符上限。 |
| 编译成功但 HTTP 无响应 | 检查应用退出状态和端口。ReBlood 不会停止其他程序。解决冲突后再次保存。 |
| 无法确认旧进程组退出 | 按日志中的组号检查残余工作进程。ReBlood 会停止切换，避免启动第二份程序。 |

## 复现实验

构建后在 ReBlood 源码目录运行以下命令。脚本使用 Bash、curl 和[临时 HTTP 示例](prototypes/fixture)，核对真实响应、进程号及端口复用。每次运行的端口和进程号会变化。

```sh
bash prototypes/run.sh "$PWD/reblood"
```

[命令验证记录](docs/readme-checks.md) · [贡献指南](CONTRIBUTING.md) · [变更记录](CHANGELOG.md) · [MIT 许可证](LICENSE)
