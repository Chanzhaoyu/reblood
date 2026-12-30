# ReBlood 任务清单

阶段 0 至 3 的获授权本地工作已完成，包括三种原生发布候选包、三平台全量检查、失败路径和安装演练、两架构 Linux 故障注入。用户已创建并推送到公开仓库 `Chanzhaoyu/reblood`，首个 GitHub 托管 CI run 在 `3a368cd` 上三平台全部通过，详见[托管 CI 首跑](docs/hosted-ci.md)。Codex 未执行推送，尚未打 tag、发布 Release、创建 tap 或对外登记，等待逐项确认。监听溢出和致命监听错误已在本机两架构及托管 Linux 两架构实测，独立物理机性能基准仍未验证。用户已确认沿用 `reblood`，1A 初步试用通过。完成一项就更新证据，未验证平台单独保留。各阶段先交付可直接使用的结果、文件与实跑命令，再列未完成、风险和决定。中文汇报，CLI 与代码注释使用英文。

## 始终遵守

- [x] 定位为可选安装的非官方 Blood Live Reload 工具，支持普通原生程序，优先 HTTP。名称不使用 blood-watch。
- [x] 保留官方 CLI、目标项目工作目录、环境、workspace 和 toolchain 选择。无需业务依赖、源码改动、配置文件、编译器 Fork。
- [ ] 持续遵守纯 Blood、标准库和官方包优先。若必须换语言、加运行时或自编译工具链，先报告原因等决定。遇官方重叠记录差异，若完整覆盖则实测后交用户决定。遇缺口提供最小复现和替代方案。
- [ ] 保留用户改动，只在隔离夹具测试，不停真实服务。每次交付核对 AGENTS.md、工作区状态、check/test、构建和对应端到端结果。
- [ ] 对外说明进程重启丢内存、切换可中断。不承诺启动失败回滚、无停机、浏览器刷新、生产守护或进程内热替换。首版无插件、配置、多服务编排或云服务。

## 阶段 0 · 已交付和确认

- [x] 核对本机 OS、架构、CLI、Clang、官方发行、更新日志、版本技能和安装要求，固定工具版本。
- [x] 核对 CLI 帮助、guide、show --sig、watch/walk、信号、进程回收、依赖声明、退出码，实测默认、显式、多入口及缺入口和 workspace。
- [x] 保留隔离 HTTP 原型，验证同端口 A→B、错误保留 B、修复 C、强杀回收、运行中及构建中退出、原子保存、新目录和 worker。
- [x] 调研官方 #2531、Fork 和后续 PR、Air、Watchexec、社区工具和三个命令名。核实 Git 包、Release、校验、脚本、tap、topic、目录、awesome 和 blood.supply。
- [x] [报告](docs/research.md)、[日志](docs/http-run.txt)、[入口实验](prototypes/entries.sh)、[原型实验](prototypes/run.sh) 已交付，暂停后取得 1A 授权。

## 阶段 1A · 本机可用

- [x] 从目标目录直接启动，先监听后构建，200ms 防抖，独立产物，失败保活，成功切换，退出回收。
- [x] 交付本机可执行文件、[构建、直接试用和卸载说明](docs/local.md)。实测普通短命令、真实 HTTP、初次失败恢复、20 次保存、参数传递和清理。用户已试用。

## 阶段 1B · 首版功能

### CLI

- [x] 默认当前目录和官方入口解析；--entry 指定限定入口；-- 后原样传参。
- [x] --delay 支持非负整数 ms/s、默认 200ms、0ms 串行；--ignore 可重复，定义根相对 glob。
- [x] --test 启动即执行一次测试，源码、测试和清单变更后重测，失败继续监听，禁止启动应用，与入口及应用参数互斥。
- [x] --help、--version 在项目外不构建；--verbose 输出原因和耗时；--no-color、NO_COLOR 和非交互终端。
- [x] 非法选项、缺值、溢出、冲突非零并显示用法。项目、工作区、入口、工具链、监听错误可操作；清单临时损坏可恢复。

### 文件和调度

- [x] 递归创建、修改、删除、重命名两端、移动、原子保存、新目录；不跟随目录符号链接；规则刷新；溢出重扫，失败明确报告。
- [x] 优先级依次为内部和产物目录、用户忽略、根 package.blood/package.lock/.env、嵌套 .gitignore 含否定、其他 .blood。
- [x] 核实测试命名；默认忽略纯测试变更，混改仍触发；锁文件回写不循环不屏蔽用户保存；.env 不解析不注入不记录值。
- [x] 末次有效变化后防抖；同一时刻一个任务；忙时合并一批，丢弃过期产物保留旧应用；切换时接收更新；退出取消所有任务且无迟到启动。

### 进程和产物

- [x] 独立会话临时目录，保留官方缓存，清理过期产物。参数数组直启并继承 cwd、环境和输出。原始诊断、编译、启动、退出、实际就绪分开。
- [x] 复核多实例隔离，成功检查可执行性，再向受管旧组发 INT，2 秒后 KILL，回收直接子进程并确认组消失，否则停止切换。禁止对其他进程或终端组发信号。
- [x] INT/TERM 清理独立构建、测试、服务组和留组 worker，覆盖父进程先退出。明确主动脱组边界。
- [x] 正常结束、崩溃、端口冲突、启动失败报告原因，等待下一次改动，不无限重启。

### 验收

- [x] 单测覆盖参数、过滤优先级、防抖和状态切换，使用可控时间。端到端用真实临时项目、构建计数、PID、就绪探测、屏障、超时和失败清理。
- [x] 正式 CLI 复跑阶段 0 全部服务场景，包括同端口复用、诊断与恢复。
- [x] 20 次保存追加一次；暂停真实构建后连续保存，无并行，只追加一批且过期产物不启动。
- [x] 纯测试、混改、忽略、锁文件回写、嵌套否定、原子保存、新目录、移动、重命名、删除、修改入口。
- [x] 路径含中文和空格，参数含空串、引号、Shell 特殊字符，无额外执行。
- [x] 立即崩溃、首次编译失败、损坏清单后恢复；空闲、构建、测试、切换中退出，worker 拒绝 INT。
- [x] 测试模式首次执行、失败后改测试重测，无应用进程。
- [x] 连续 100 次有效重启，记录失败、端口、僵尸、临时文件、资源趋势。
- [x] macOS arm64 [本机验收记录](docs/1b.md) 和 [运行方法](docs/local.md)。
- [x] Linux arm64、x86_64 分别在 Docker Desktop Ubuntu 24.04 容器执行[同一套检查、端到端测试和 100 次重启](docs/linux.md)。覆盖进程组、inotify、新目录和退出清理。x86_64 使用 Rosetta 转译，不当作实体 x86_64 证据。
- [x] GitHub 托管 runner 复核。2026-12-30 UTC，原生 `ubuntu-24.04` x86_64、`ubuntu-24.04-arm` 和 `macos-15` arm64 在 `3a368cd` 全部通过完整检查、Linux 故障注入及安装演练。记录见[托管 CI 首跑](docs/hosted-ci.md)。
- [ ] 独立物理 x86_64 硬件上的性能、长时间稳定性和缓存命中率基准。
- [x] 额外故障注入验证真实内核 inotify 队列溢出重扫恢复，以及受控的不可恢复 inotify 读取错误。arm64、x86_64 结果见[故障注入报告](docs/fault-injection.md)，并纳入 Linux 的 `scripts/check.sh`。

## 阶段 2 · 开源文档，已交付

- [x] [英文 README](README.md) 和[中文 README](README.zh-CN.md)，定位、非官方早期声明、真实演示、安装卸载、30 秒上手、参数、竞品比较、平台版本、限制与排障。
- [x] 分开说明预编译工具、开发目标项目、源码构建三类依赖，项目无改动、退出行为及 .env 语义。
- [x] [MIT LICENSE](LICENSE)、[CHANGELOG](CHANGELOG.md)、[CONTRIBUTING](CONTRIBUTING.md) 已添加。LICENSE 当前署名为 ChenZhaoYu，保留工作区已有声明，公开前由用户核对。
- [x] [逐条实跑 README 命令](docs/readme-checks.md)，保留[演示动图](docs/assets/demo.gif)与[终端记录](docs/assets/demo.txt)。未发布的安装命令只在[远程安装草稿](docs/install-draft.md)。

## 阶段 3 · 本地准备、演练与提交已完成，未发布

- [x] 准备 [Linux 和 macOS CI](.github/workflows/ci.yml)，[固定 Blood 0.0.26 和各平台摘要](scripts/setup-blood.sh)。本机 macOS 使用隔离工具链跑通 [check、test、lint、构建和关键端到端](scripts/check.sh)。Linux arm64、x86_64 在 Docker 本机复验。CI 拉取锁定包及来源凭证，验收启动失败在 Linux 的退出码 127 差异。
- [x] 准备 [tag 工作流](.github/workflows/release.yml) 和[原生归档脚本](scripts/package.sh)，三种 runner 各自构建与测试本平台包，再由[组合脚本](scripts/assemble-release.sh)核对成员并写统一摘要。只上传待审 Actions 构件，无自动发布权限。
- [x] [安装脚本](install.sh) 支持版本、目录、macOS arm64、Linux arm64/x86_64 平台检测、两种 SHA-256 工具和校验后替换。[回环演练](tests/install.sh) 在三个环境覆盖全新安装、升级、卸载、摘要错误、下载失败、响应截断、不支持平台、错误版本和旧文件保留。
- [x] 分别在 macOS arm64、Linux arm64、Linux x86_64 构建独立的 `reblood` + `LICENSE` 归档。逐包核对成员、ELF/Mach-O 架构和动态依赖，没有通用程序、其他平台文件、Blood 运行时、工具链、缓存或临时产物。
- [x] [归档负向测试](tests/release.sh) 覆盖缺平台、夹带运行时成员和安装脚本漂移。组合清单只列三份归档与 `install.sh`，使用相对路径。
- [x] 使用安装后的最终候选二进制在三个环境复跑 HTTP 实验。[本地演练日志](docs/release/rehearsal.txt) 已保存。
- [x] 最终脚本在 macOS arm64、Linux arm64、Linux x86_64 各重跑完整 `scripts/check.sh` 并退出 0。Linux 运行同时覆盖真实 inotify 溢出和致命读取错误注入；三平台分别对最终原生包执行 `tests/install.sh`。
- [x] 对先前首次后台检查中的一次偶发强制回收进行复核，新构建候选连续 10 次 `prototypes/run.sh` 全部通过，20 次 `force` 全部对应故意忽略 INT 的 C 夹具，未复现正常 A/B 超时。记录见 [1B 复核](docs/1b.md#重复回收复核)。
- [x] 将项目与三平台发布准备提交到本机 Git 的 `main`，生成包留在忽略的 `dist/`。用户随后添加公开远端 `Chanzhaoyu/reblood` 并推送已有提交，见[托管 CI 首跑](docs/hosted-ci.md)。
- [x] 追加 Linux 故障注入与重复回收验证，更新 CI 入口、Linux 原始日志、[故障报告](docs/fault-injection.md)和本清单，并再次仅提交到本机 `main`。产品 Blood 源码和三份归档摘要未变。
- [x] 准备 [Release 正文](docs/release/notes.md)、[Homebrew 配方](docs/release/reblood.rb.in)、[topic、社区目录、awesome PR 和 Discord 文案](docs/release/outreach.md)及[远程安装草稿](docs/install-draft.md)。

### 发布前待确认与线上验证

- [ ] 公开发布前由用户确认现有 `Copyright (c) 2026 ChenZhaoYu` 署名与公开仓库主体一致，决定 macOS 签名和公证方案。

- [ ] 确认发布版本 `v0.1.0` 与包含最新文档同步的目标提交，继续检查公开文件中的本机路径及依赖许可。公开仓库 `Chanzhaoyu/reblood` 已由用户建立。
- [ ] 取得对应授权后验证标签触发的 `release.yml`、候选 Actions 构件上传与下载。基础托管 CI 已通过，标签流程仍待实测。
- [ ] 若公开前改动提交、工具链、版权或许可证，重新生成三种原生包及摘要，并重跑安装演练；不得直接沿用本机候选摘要发布远端构建产物。
- [ ] 取得对应授权后验证 Release 下载、远程安装、tap 安装测试与升级卸载。只把已实测的渠道加入正式 README。

### 对外操作逐项审批

每项执行前先展示内容、目标与影响，等待用户单独批准。禁止通过测试或自动化绕过。

- [x] 建仓或 git init。用户已公开创建 `Chanzhaoyu/reblood`；本地已有 `.git`，不重复初始化。
- [x] 推送。用户已将 `main` 的 `d61f818`、`3a368cd` 推送到 `origin/main`；后续文档同步提交仍需单独批准。
- [ ] 打 tag
- [ ] 发布 Release
- [ ] 创建 tap
- [ ] 设置公开 topic 或提交社区目录
- [ ] 提 PR
- [ ] 对外评论或发帖
