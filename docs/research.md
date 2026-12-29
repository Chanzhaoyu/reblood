# ReBlood 阶段 0 可行性报告

**结论**　2026-12-29 在 macOS arm64 上验证通过。纯 Blood 监督进程配合官方包，可以先编译、成功后再重启同端口的原生 HTTP 服务。一次故意的语法错误期间，旧服务仍返回 `B 3434`。修复后变为 `C 3510`。见[实测输出](http-run.txt)（仅替换随机临时路径）。

在仓库根目录执行下面两条命令。第一条自动完成全部 HTTP 实验，第二条验证入口并实际运行编译产物。需要 Blood 0.0.26、Clang、Bash、curl 和常用 Unix 工具，首次获取官方包需要网络。每轮使用临时目录，无需安装 ReBlood。

```sh
bash prototypes/run.sh
bash prototypes/entries.sh
```

- **边界**　这是隔离原型。根包保留原问候程序，尚无可供业务项目使用的 `reblood`。切换会短暂断开、丢掉内存状态。未验证 Linux、脱组进程或启动失败回滚。
- **阻塞项**　本机核心路径无阻塞。没有清单入口时 CLI 不自动推断，必须传入口。旧版本固定值可能被官方启动器拒绝。阶段 1 须补上组退出确认、并发保存和错误恢复。
- **建议**　暂用 `reblood`，存在非 Blood 项目同名。优先本机试用，再做跨平台验证、双语文档，最后依次考虑 GitHub Release 和 SHA-256、安装脚本、自建 tap、主题与社区索引。每项外部操作单独授权。
- **证据口径**　全文外链的查询日期均为 **2026-12-29**，含下表每一行。本机命令同日执行。外部项目按官方文档、源码和作者自述区分，未运行第三方二进制。

## 本机可复现证据

### 环境和边界

`uname -a`、`sw_vers`、`which -a blood clang`、`blood toolchain list`、`blood --version`、`clang --version` 均返回 0。macOS 27.2.1 (26B131)，Darwin 27.2 arm64。启动器 `/Users/redon/.blood/bin/blood`，已装 0.0.25 与默认 0.0.26，实际输出 `blood 0.0.26 (#26b18274, store vintage #33f2e756)`。系统 `/usr/bin/clang` 为 Apple Clang 21.0.0，三个包均能链接原生程序。未切换默认版本。

[官网](https://blood-lang.org/)与[官方仓库](https://github.com/anomalyco/blood/tree/v0.0.26)对应的 [Changelog](https://blood-lang.org/changelog.html#v0.0.26) 将 v0.0.26 标为 latest，提交 5e39bf1。[正式发布](https://github.com/anomalyco/blood/releases/tag/v0.0.26) 时间为 2026-12-28 19:13:20 UTC（北京时间 29 日），[latest API](https://api.github.com/repos/anomalyco/blood/releases/latest) 显示非草稿、非预发布，有 macOS arm64、Linux x86_64/arm64、Windows x86_64 和校验清单。按本机 `~/.blood/toolchains/v0.0.26/share/skill/SKILL.md` 和[对应说明](https://github.com/anomalyco/blood/blob/v0.0.26/README.md)，原生构建需 Clang 16+，macOS 15+ arm64，Linux x86-64-v3、glibc 2.27+ 或 Linux arm64（默认 Armv8.2 dotprod，generic 可降低要求）。未在最低版本实测。平台有编译器资产不代表本工具已支持。

根包和 [probe/package.blood](../prototypes/probe/package.blood) 写入 `toolchain: "0.0.26"`。目标夹具无此固定值。原型进入临时项目后用继承的 PATH 查找 `blood`，cwd 保持当前目录，env 为 None，未注入 BLOOD_TOOLCHAIN。官方规则见[包指南](https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/packages.md)。启动器会检查父级 workspace。仅看 `--version` 不能判断项目构建是否可用。

### HTTP 与进程

[监督进程](../prototypes/probe/main.blood) 先 attach，再用参数数组运行 `blood build --dev -o <tmp>/vN`。每次产物独立。编译器继承输出，成功后才停止前一服务。直接子进程由线性句柄持有。[服务](../prototypes/fixture/main.blood) 使用 Net.listen、accept、recv_upto 和 send，仅绑定 127.0.0.1，返回版本和自身 PID。worker 由同一二进制启动，同组且捕获 INT。C 也捕获 INT。Bash 只负责实验控制和断言。

[run.sh](../prototypes/run.sh) 最终退出 0。以下为同一轮，端口 39582。预期均和实测一致。

|操作和判据|观察结果|
|---|---|
|启动，响应 PID 必须匹配启动记录|HTTP A 3370，worker 3377|
|同目录 mv 原子替换，旧组消失|收到 version.blood，HTTP B 3434，worker 3441，A 无需强杀|
|原地写入 invalid source，等待诊断再请求|version.blood:1:1 syntax_error，构建失败，仍为 B 3434|
|原子修复，无需重启监督进程|HTTP C 3510，worker 3517，B 组消失|
|创建 new/sub/extra.blood，C 忽略 INT|捕获新子目录文件，等待预算 2 秒后 force 3510，abort 回收，同端口 C 3625，worker 3633|
|运行中对监督进程发 INT|force 3625，监督进程返回 0，全部已记录进程组消失。同端口再启动 A 3752|
|保存后暂停真实构建，向监督进程发 TERM|确认构建 3792 的父 PID 和独立 PGID，SIGSTOP 后看到 cancel build。启动次数未增长，A 和 worker 3760 退出，各组消失|
|再次绑定并退出|同端口 HTTP A 3819，worker 3820，TERM 退出 0|

编译完成看 built，启动看 started，就绪由 curl 验证完整响应。每次请求上限 1 秒，轮询条件上限 30 秒。信号由脚本模拟，未手敲终端 Ctrl-C。组长 PID=PGID 和 worker PGID 用 ps 验证，退出用 kill -0 探测负 PGID，包含原父进程先退出而 worker 留组的情况。以实际再启动证明可复用，未测量毫秒级释放时延。脚本 EXIT trap 清理临时文件和受管进程，失败兜底只针对命令含该临时路径的已记录组。随机高端口有碰撞可能，遇到占用请重跑，不终止外部服务。

首轮 Bash 异步作业继承忽略 INT，A/B 也走了强杀。现在只在启动监督进程时启用作业控制，并断言 A/B 不出现 force。未对工具链下载、脚本前置编译设置独立超时。原型在切换前调用 abort，组消失由外部脚本核对，尚未在监督进程内阻止残余组存在时启动。没有证明任意构建孙进程、主动 setsid 的守护进程都能回收。未实现阶段 1 的过滤、事件积压处理、异常重启策略或压力验收。

### 入口和版本实验

[entries.sh](../prototypes/entries.sh) 创建两个不同命名空间，函数分别返回 11 和 22。以下为 `blood build --dev [ENTRY] -o <独立路径>`，0 表示编译成功，程序返回值另列。脚本自身返回 0。

|清单与源码|ENTRY|预期和实测|
|---|---|---|
|无 entry，一个 main|省略 / demo.main|2，提示补 entry / 0，程序 11|
|无 entry，两个 main|省略 / demo.other.main|2 / 0，程序 22|
|entry 为 demo.main，两个 main|省略 / demo.other.main|0，程序 11 / 0，程序 22|
|无 entry，只有 lib|省略|2，同样提示缺 entry|

因此可直接委托 CLI，入口用限定符号名。不能依据文件数量或正则代选。无入口时保留原诊断并指导显式选择。补充工作区实验如下，在空临时目录执行。

```sh
mkdir a b
echo 'Workspace { members: ["a","b"], toolchain: "0.0.26" }' >workspace.blood
for x in a b; do
  echo "Package { name: \"$x\", entry: \"$x.main\" }" >"$x/package.blood"
  printf 'namespace %s\npub fn main() {}\n' "$x" >"$x/main.blood"
done
blood build --dev
blood build a.main --dev -o "$PWD/demo"
(cd a && blood build --dev)
```

根无 package 时返回 2，提示进入成员或传入口。显式选择返回 0。进入 a 返回 0，默认输出成员目录下的 a。把上面版本改成 0.0.25 重试，三条均返回 2，报告最低允许 checkout pin 为 0.0.26。应由项目所有者确认可信版本或升级，工具不应覆盖这一检查。

### API 和验证命令

在根目录运行 `blood --help`、`blood build -h`、`blood run -h`、`blood test -h`、`blood pkg -h`、`blood show --help`、`blood guide`、`blood guide std`、`blood guide list`、`blood guide packages`、`blood pkg search watch` 和 `blood pkg search walk`，均成功。build 支持 --dev、--release、-o、--emit exe 等。run 的命令形态为 `blood run [ENTRY | FILE.blood] [-- ARGS...]`。test 支持 TARGET、-k、--list、--timeout 等。实测 `blood run --watch` 与 `blood test --watch` 均为 unknown flag，退出 2。

在 prototypes/probe 中复查以下命令（正向查询退出 0）。

```sh
blood show --sig watch.Watch.open watch.Watch.attach watch.Watch.next_batch walk.Walk.new
blood show --sig std.sys.Child std.sys.Command std.sys.Signals std.sys.Process
blood show --sig std.sys.spawn_io std.sys.IoChild.try_wait std.sys.IoChild.wait_within std.sys.IoChild.wait std.sys.IoChild.abort std.sys.ProcSys.kill
blood show std.sys.SpawnOptions std.sys.IoChild.abort std.sys.IoChild.try_wait
```

关键签名摘记，省略命名空间和部分效果声明。

- `Watch.open(move cfg: Config) -> Watch`，`Watch.attach(mut w: Watch, root_arg: str) -> Option<u32>`，`Watch.next_batch(mut w: Watch, mut out: Vec<Event>, wait_ms: u64) -> u64`。后者需要 Libc、Fs、Clock，可失败。Event 有 path 和 kind。原型合并 80ms，轮询等待 40ms。另有 take_overflow、rescan，未做溢出测试。`walk.Walk.new(move opts: Options) -> Walk` 可用于扫描。[watch](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/watch) 在 macOS 使用 FSEvents，Linux 使用 inotify/epoll。[walk](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/walk) 提供忽略规则功能。
- `blood pkg add watch` 首次拒绝不完整授权，未改文件。按诊断声明 .Blood、Clock/Env/Fs 和 allow_ffi，给 watch → walk 授 Env/Fs 和 allow_ffi，本包用 `ffi: Ffi {}` 提供 Libc/ProcSys。运行 `blood pkg lock` 成功，锁定 watch、walk、git.config 三项于同一官方提交。无自写 C、无额外运行时。
- `argv_command(argv: Vec<str>) -> Command`、`spawn_io(cmd: Command, options: SpawnOptions) -> IoChild`。显式继承 stdout/stderr，stdin Null，own_group true。Child 是内部阶段数据结构。`blood show --sig std.sys.Child.wait` 返回 2。实际用 `IoChild.pid(c) -> u32`、`try_wait(mut c) -> Option<Exit>`、`wait_within(mut c, timeout_ns: u64) -> Option<Exit>`。Exit 有 Code、Signal、Unknown。普通消费接口 `wait(move c) -> Exit`。原型选择 `abort(move c)`，按[标准库实现](https://github.com/anomalyco/blood/blob/v0.0.26/std/sys/process/capture.blood) 会杀受管组并回收，组长已回收时仍可清理留组后代。
- `Signals.open(signals: Vec<Signal>) -> SignalWatcher`、`try_recv(w) -> Option<Signal>`、`wait(w, timeout_ns: Option<u64>) -> Option<Signal>`、`close(move w)`。Process.kill 的 pid 为 u64。组信号用 `ProcSys.kill(pid: i32, sig: i32) -> i32`，仅向自己启动且 PID 大于 1 的组取负发 INT。未全面处理系统调用失败和 PID 复用竞争。

根、probe、fixture 分别执行 `blood test`、`blood lint`、`blood build -o <临时文件>`、`blood check`，最终均为 0，各 1 项测试通过，lint 零发现。子包最初无测试，test 退出 2，已加入响应身份和文件后缀测试。真正进程行为由上述两个 Bash 实验覆盖。

## 官方状态和替代工具

|证据类别（查询 2026-12-29）|能力与差异|
|---|---|
|官方已发布|[发布页](https://github.com/anomalyco/blood/releases/tag/v0.0.26)及本机 build 帮助支持 --export-rt 和 --emit dylib，同版运行时与宿主配合，可用 --state-type。此路径要求专用宿主。watch、walk 解决文件事件和遍历，服务构建及进程切换仍需调用方实现。|
|待办|[Issue #2531](https://github.com/anomalyco/blood/issues/2531) 仍 open，要求构建失败保活、TERM 和超时、跳过纯测试改动，提及测试模式。[事件记录](https://api.github.com/repos/anomalyco/blood/issues/2531/timeline) 与 [PR 搜索](https://github.com/anomalyco/blood/pulls?q=is%3Apr+%22run+--watch%22) 未找到实现该提案并合入的 PR。额外查 watch mode、watch restart、2531，核对发行说明和本机参数。命中的 [#4734](https://github.com/anomalyco/blood/pull/4734) 仍开放，涉及网站统计。搜索范围无法排除改名或未公开工作。|
|Fork，作者自述和源码|[原型评论](https://github.com/anomalyco/blood/issues/2531#issuecomment-8121464584) 称已在 Fork 验证，按其[提交中的实际文件](https://github.com/adamliuio/blood/blob/4d31c5e8a083a2446f2eb409f6faafe9cb81a274/compiler/drive/cli/watch.blood)核对了工作树轮询、120ms 合并、独立产物、成功才换、TERM 后等 2 秒、own_group false。可参考失败保活和调度测试。依赖改版编译器且共享前台组，未本地编译或复验。|
|Air，上游源码|[默认配置](https://github.com/air-verse/air/blob/master/runner/config.go) 针对 Go，默认构建到 tmp/main，扩展名无 blood，延时 1000ms。Blood 需指定构建、入口、过滤等。[调度](https://github.com/air-verse/air/blob/master/runner/engine.go) 用锁串行、更新取代旧批次，Unix 默认构建失败保留旧服务，stop_on_error 可改。Windows 有预停逻辑。[Linux 退出](https://github.com/air-verse/air/blob/master/runner/util_linux.go) 默认直接杀进程树，可开 send_interrupt 配 kill_delay。|
|Watchexec，上游手册|[命令手册](https://github.com/watchexec/watchexec/blob/main/doc/watchexec.1.md) 支持按扩展名、默认 50ms 合并、忙时默认忽略，可选 queue 或 restart。Unix 默认 TERM，10 秒后强杀，支持组或会话。推断用 `watchexec -r -e blood -- blood run` 会先停正在运行的命令，后一次编译失败无法保留旧 HTTP 服务，需要额外协调。未实跑此命令。|
|独立社区工具，自述|[blood-watchexec](https://github.com/yuseferi/blood-watchexec) 是部分移植，支持 queue/restart，默认忙时忽略并披露可能漏掉前 150ms 的保存。[bwatch](https://github.com/AzrielTheHellrazor/bwatch) 提供递归监听、过滤、合并和命令执行。[nodemon-blood](https://github.com/Angroys/nodemon-blood) 是 macOS 的部分实现，兼容部分 nodemon.json。文档均未证明默认提供 Blood 编译成功才交接的流程。|
|名称相近|[anomalyco/blood-watch](https://github.com/anomalyco/blood-watch) 按 GitHub 仓库统计 Blood 源码并发布数据。[ruxir-ig/blood-watch](https://github.com/ruxir-ig/blood-watch) 定时重跑命令并突出输出变化。排除该名字。|

检索了 GitHub 的 topic:blood-lang 结合 watch、reload、restart in:readme、live reload in:readme，以及相关列表。当前没有发现已发布且有充分证据完整覆盖需求的方案。通用命令执行工具和 Fork 的行为没有当作本机对比实测。

## 命令名查重

2026-12-29，GitHub 仓库搜索按 `名称 in:name`，再不区分大小写比较完整仓库名。Homebrew 查[官方 formula](https://formulae.brew.sh/api/formula.json)的 name、[cask](https://formulae.brew.sh/api/cask.json) 的 token。社区查 [Blood Watch 实时 CSV](https://blood-watch.kit-langton.workers.dev/data/repos.csv) 仓库名、[Bloodawesome 数据](https://bloodawesome.pages.dev/projects.json)（1245 项）、[Blood Supply 索引](https://blood.supply/api/registry)（152 项）和 [TechDev009 列表](https://github.com/TechDev009/awesome-blood)。

|命令|GitHub 搜索结果|Homebrew / 上述 Blood 目录|建议|
|---|---|---|---|
|[reblood](https://github.com/search?q=reblood+in%3Aname&type=repositories)|17 条，6 个完全同名，如[献血匹配项目](https://github.com/Thamizh-official/reblood)|均未见精确命中|首选，短且沿用工作名，需接受搜索混淆|
|[bloodrerun](https://github.com/search?q=bloodrerun+in%3Aname&type=repositories)|0|均未见精确命中|优先避重时选它，描述直接|
|[bloodbounce](https://github.com/search?q=bloodbounce+in%3Aname&type=repositories)|0|均未见精确命中|备选，含义较间接|

未覆盖各仓库产物名称、第三方 tap、私有仓库、商标或全球命令空间。目录有同步延迟。GitHub topic 页面直连返回 429，改用 GitHub 搜索 API。官网 [/community/](https://blood-lang.org/community/) 和 [/watch/](https://blood-lang.org/watch/) 在查询时返回 404，采用仓库提供的可访问站点。以上均不能据以推断项目不存在。

## 分发与发现渠道

以下均为研究记录和未来步骤，未发布、提交、加星或创建远端资源。可靠性按是否能直接取得并核验指定版本判断。各链接查询日期为 2026-12-29。

|渠道|可操作步骤和条件|判断|
|---|---|---|
|Git tag 和 Blood 包|[官方包指南](https://github.com/anomalyco/blood/blob/v0.0.26/docs/guide/packages.md) 明示没有中心注册表。库在公开仓库提供 package.blood 和版本 tag。使用方 `blood pkg add github:owner/repo@v0.1.0`，子目录加 --path，或声明 `Dep { name: "lib", source: .Git { url: "https://github.com/owner/repo.git", tag: "v0.1.0" } }`，审查授权并锁定 package.lock。可固定完整 SHA。|官方支持的源码依赖，pkg search 只查内置目录。不能用 pkg add 为用户安装 CLI。ReBlood 不要求业务项目添加依赖。|
|GitHub Releases|按[发布流程](https://docs.github.com/en/repositories/releasing-projects-on-github/managing-releases-in-a-repository)审核提交、版本 tag 和草稿，附各已验平台归档和 SHA256SUMS.txt，参考[Blood 资产](https://github.com/anomalyco/blood/releases/tag/v0.0.26)。下载指定资产，在隔离目录用 macOS shasum -a 256 或 Linux sha256sum 对照唯一对应条目再解包，验证 --version。|首选可复现入口。校验发现损坏，同源校验文件不能单独证明发布人身份。|
|安装脚本|参考[官方安装脚本](https://github.com/anomalyco/blood/blob/v0.0.26/tools/install/install.sh)。先下载审阅，允许选版本和目录，识别 OS/架构，临时下载，严格核验摘要后在同文件系统替换；失败保留原文件，卸载只删受管二进制。|依赖 Release、网络和系统工具。待做错误摘要、断网、升级、卸载演练。|
|自建 Homebrew tap|按[tap 指南](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap)和[配方说明](https://docs.brew.sh/Formula-Cookbook)，准备 owner/homebrew-tap、Formula/reblood.rb，分系统架构指向固定 Release 和 sha256，bin.install，加版本测试。未来验证 `brew install owner/tap/reblood`、brew test、升级、卸载及 untap。|便于更新，需同步维护配方和信任来源，不代表进入 core。|
|GitHub topic 与统计|按[主题说明](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/classifying-your-repository-with-topics)，公开后在 About 设置 blood-lang，提供准确描述和 README。[Blood Watch](https://github.com/anomalyco/blood-watch) 最近推送 12-26，自动发现，随后查 CSV。|发现渠道，不能保证入选或更新时限。|
|社区目录|[Bloodawesome](https://github.com/eduardozf/bloodawesome#add-your-project) 12-29 推送，要求至少 1 星、100 行 Blood，代码占比 30% 或至少 5% 且名称或描述含 blood。漏收可提项目 issue 或 include/overrides PR。[Everything Blood](https://github.com/objcCodingTogether/everything-blood) 要求 PR 附 URL、摘要和截图或预览。|自动发现和人工审核并存，发布后查实际页面。|
|活跃 awesome-blood|[TechDev009](https://github.com/TechDev009/awesome-blood) 12-29 推送，自述每 6 小时同步，也有 issue 表单。[build-on-blood](https://github.com/build-on-blood/awesome-blood/blob/HEAD/CONTRIBUTING.md) 12-29 推送，公开可访问链接、分类和中性描述，运行 scripts/check_awesome.py 后附输出向 main 提 PR。[hashgraph-online](https://github.com/hashgraph-online/awesome-blood#contributing) 12-29 推送，要求 README 单行字母序 PR 和作者给两个仓库加星，建议暂缓。[usamaejaz](https://github.com/usamaejaz/awesome-blood#contributing) 12-28 推送，需链接和一行说明，性能数字须有来源。|推送日期来自 [GitHub 仓库查询](https://github.com/search?q=awesome-blood+in%3Aname&type=repositories)，可能含自动维护，不能推断人工响应速度。|
|其他包索引|[Blood Supply](https://blood.supply/registry/) 的[表单逻辑](https://blood.supply/registry/registry.js) 要求登录，填公开 GitHub owner/repo、稳定 tag 如 v1.0.0 和可选子目录，预检后发布固定提交，新版本另打 tag。[Bloodbank](https://github.com/consolelabs/bloodbank) 12-29 推送，自述发现 GitHub 包并安装、类型检查。|均为第三方。Supply 可读索引，未确认维护周期或纯 CLI 是否适合被收录。没有理由为此让用户引入库依赖。|

## 暂停点

建议确认是否沿用 reblood，以及是否授权阶段 1A。当前没有改编译器、安装 Fork、改默认工具链或接触真实服务。工作区初查 git status 显示非 Git 仓库，之后出现无提交的 .git，来源未核实。本次未执行 git init、暂存、提交或发布，保留现状。
