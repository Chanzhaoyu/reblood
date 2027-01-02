# ReBlood settings / 配置与参数

Run `reblood init` to create `.reblood.toml` or `reblood init -c web.toml` for a named file. Existing files are preserved. Run `reblood -c web.toml` to load only that file. Paths are relative to the working directory. Restart after edits.

默认读取当前目录的 `.reblood.toml`，文件不存在时使用默认值。显式指定的文件缺失、语法错误或未知配置项都会阻止启动。所有配置项均可省略。修改后重启生效。

`reblood init` 从运行时默认值生成配置。下表使用 TOML 点号表示分组，例如 `watch.delay` 对应 `[watch]` 下的 `delay`。空字符串入口沿用项目清单。旧版顶层字段仍可使用，同一项不能同时写在顶层和分组内。

| TOML | CLI | Default / 规则 |
| --- | --- | --- |
| `tmp_dir` | `--tmp-dir DIR` | `"tmp"`，项目内的相对目录，不允许 `..` 和符号链接 |
| `build.timeout` | `--timeout TIME` | `"0ms"`，默认不限时。可用 `"60s"` 等非负整数秒或毫秒。单次构建、检查或测试超时会停止该任务，保留运行中的应用 |
| `run.stop_timeout` | `--stop-timeout TIME` | `"2000ms"`，POSIX 重启时等待旧进程组优雅退出的宽限时间，超时后强杀 |
| `run.stop_signal` | `--stop-signal SIG` | `"SIGINT"`，POSIX 优雅关闭信号，支持 `"SIGINT"` 或 `"SIGTERM"` |
| `run.env_file` | `--env-file FILE` | `""`（默认不加载）。指定项目内相对路径后，在启动应用前读取并注入未覆盖的 UTF-8 环境变量（文件内同名键后者覆盖前者） |
| — | `-C, --dir DIR` | 当前目录。指定目标项目目录，默认配置与临时目录随之解析到该目录（显式 `-c` 仍按调用路径解析） |
| `watch.loop_guard` | `--no-loop-guard` | `true`，连续 10 次在任务执行期间或完成、启动后 200ms 内触发下一轮任务时暂停 5 秒。保留待处理修改。可用 `--no-loop-guard` 临时关闭。自动生成文件应优先加入忽略规则 |
| `watch.delay` | `--delay TIME` | `"50ms"`，最后一次修改后等待非负整数毫秒或秒。连续修改时，从首次修改起最多防抖 2 秒或配置时长，取较大值 |
| `watch.exclude_dir` | — | `["node_modules"]`，设置时替换默认列表。单个目录名匹配任意层级，带斜杠的路径相对于项目根目录 |
| `watch.ignore` | `--ignore GLOB` | `[]`，相对根目录的忽略规则，如 `["generated/**", "**/*.gen.blood"]` |
| `watch.include_ext` | `--include-ext EXT` | `[]`，附加扩展名，不带点，如 `["html", "css"]` |
| `build.entry` | `--entry NAME` | 使用清单入口，可指定 `"demo.main"` |
| `build.args` | `-- ARGS...` | `[]`，原样传给应用，如 `["--port", "8080"]` |
| `log.verbose` | `--verbose` | `false`，显示触发文件和耗时 |
| `log.no_color` | `--no-color` | `false`，禁用工具和编译器彩色输出 |
| `log.clear` | `--clear` | `false`，在交互终端（TTY）开始新一轮重载前清屏 |

CLI values override configuration. Repeated `--ignore` and `--include-ext` append to the configured lists. Both `--check` and `--test` ignore configured entry and arguments and reject explicit `--entry` or `--`.

命令行优先，只有 `--ignore` 和 `--include-ext` 采用追加方式，可重复使用。测试模式用 `reblood --test`，配置中的程序入口与参数自动跳过。

## 诊断与检查

ReBlood 的 CLI 提示使用英文。构建、检查或测试非零退出后，ReBlood 会通过 Blood 的离线命令诊断旧版工具链 pin 冲突；`reblood doctor` 仍会在运行前主动检查。如果 Blood 明确拒绝过旧的版本，ReBlood 会提示固定版本、最低版本与处理办法，并继续监听。修正清单后保存即可重试。使用 `--verbose` 可查看原始诊断。ReBlood 不会自动改写项目或覆盖 `BLOOD_TOOLCHAIN`。

`reblood doctor` 读取项目配置，显示 Blood 命令行版本和显式工具链选择，运行 `blood --frozen --no-color check`。由 Blood 自己解析工作区和版本固定值。冻结检查不会下载编译器或依赖，缺少缓存时请检查版本并运行 `blood pkg fetch`。诊断还会检查 `BLOOD_CC` 或 `clang` 的版本、临时目录可写性和实际监听能力。失败时返回非零状态。诊断不启动应用，无法代替完整的编译和链接测试。

`reblood --check` 首次启动和保存后均执行 `blood check`。可以在包目录或工作区根目录使用，不能同时指定 `--test`、`--entry` 或 `--`。命令行的 `--timeout 0ms` 可以临时取消配置中的超时。终端使用彩色状态标签，重定向、`NO_COLOR` 和 `--no-color` 保留纯文本输出。

## Watch rules / 监听规则

- ReBlood watches Blood sources, root `package.lock` and root `.env`. Check and test modes include `*_tests.blood`, `*_spec.blood` and `tests.blood`.
- `.git`, `.blood`, session directories and the configured temporary directory are skipped. Explicit exclusions take precedence over root `package.blood`, `package.lock` and `.env`. Other files follow nested `.gitignore` rules.
- 修改 `.gitignore` 时，ReBlood 更新对应规则，仅扫描此前跳过、现在重新可见的目录。单独修改规则不会触发构建。
- 每次运行在临时目录中创建独立的 `.reblood.blood-tmp-*` 子目录。正常退出仅删除本次子目录。Blood 的编译器和依赖缓存继续由 Blood 管理。
- 交互终端（POSIX TTY）下输入 `rs` 并回车可立即手动重启当前任务；Windows 暂不支持 `rs` 手动重启、优雅关闭信号和 `update`/`uninstall`。
- 监听规则只决定何时触发任务。Blood 决定编译哪些文件。修改 `.env` 会触发重建；默认不加载其中的变量，显式配置 `--env-file` 或 `[run] env_file` 后才会在启动应用前注入（不覆盖已有系统环境变量）。前端文件变化触发 Blood 重建，浏览器需手动刷新。

## 构建缓存与耗时

每次会话使用独立的 `app-current` 输出路径。Blood 自行判断是否复用缓存。重新构建前会为正在运行的版本保存独立快照。若快照无法创建，ReBlood 跳过本次构建并等待下一次修改。已有配置中的 `delay` 不会随默认值更新，可使用 `--delay 50ms` 覆盖。

`--verbose` 显示从收到最后一次相关事件到准备任务的等待时间（含排队和防抖）、快照耗时、构建或测试耗时，以及进程切换和总耗时。总耗时截至新进程创建成功，不含应用初始化或 HTTP 就绪时间。首次启动从准备任务开始计时。

## What happens during a restart?

Only one build or test runs at once. Saves during a job form one pending batch. ReBlood discards outdated builds. After a successful build, it checks the executable and sends SIGINT to the old process group. It allows the leader two seconds to exit, kills remaining group members, and checks that the group is gone before launch.

The application inherits the working directory, environment, stdout, and stderr. Standard input is closed to interactive use. Ctrl-C and SIGTERM cancel pending work. ReBlood leaves Blood's shared cache in place. Processes that deliberately leave their group can outlive the session.

**A restart loses in-memory state and can interrupt requests.** If a replacement cannot start, or ReBlood detects a nonzero exit or signal within 500 ms of launch, it tries the previous executable once with the same arguments. This starts a new process. A clean exit, a later crash or a failed retry leaves ReBlood waiting for edits. The startup check observes process exit only and does not probe HTTP readiness. Live reload here means automatic rebuild and restart. It does not refresh browsers, patch a running process, or supervise production services.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Missing CLI or build tools | Check PATH and the target's toolchain pin. Try `blood build --dev` in the package directory. |
| Blood reports an older checkout pin | Blood 0.0.30 no longer selects older pinned versions automatically. Upgrade the target project or, for a trusted checkout, explicitly select its pinned version. For example, run `BLOOD_TOOLCHAIN=0.0.28 reblood` on macOS or Linux for a project pinned to 0.0.28. |
| Missing or ambiguous entry | Enter a workspace member or pass `--entry` at the workspace root. Blood 0.0.30 needs a manifest entry or an explicit name, even for one main function. |
| No restart after a save | Use `--verbose`. Check the watch root, ignore rules, and test filename. Check directory permissions and file descriptor limits if coverage is lost. |
| Build succeeded but HTTP is unavailable | Check the application's exit status and port. ReBlood leaves unrelated processes alone. After resolving a conflict, save again. |
| Group exit could not be confirmed | Inspect the logged group ID and its workers. ReBlood stops the handoff to avoid starting a second copy. |
