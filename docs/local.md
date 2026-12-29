# ReBlood 1B 本机试用

已在 macOS arm64、Blood 0.0.26、Apple Clang 21 验证，并在 [Docker 中的 Linux arm64、x86_64](linux.md) 复验。工具是原生可执行文件。目标项目需要能用官方 Blood CLI 构建，并在 PATH 中找到 blood。

## 在项目里运行

在包含 `package.blood` 的目标目录执行下面这条命令。先确保业务程序所需端口空闲，ReBlood 只管理自己启动的进程。

```sh
/Users/redon/Code/reblood/reblood
```

默认使用清单的 entry。没有默认入口时用 `--entry` 加实际限定名，例如 `/Users/redon/Code/reblood/reblood --entry demo.main`。在多包工作区可进入成员目录，或在工作区根指定入口。只监听启动目录及子目录。

如果应用平时接受 `--port 8080`，可执行 `/Users/redon/Code/reblood/reblood -- --port 8080`。分隔符后的参数原样传给程序。环境和当前目录沿用启动时的值，程序标准输入连接空设备，输出和错误保留。

看到 started 表示进程启动。HTTP 就绪请看业务日志或用真实接口确认。修改源码并保存，末次变化后等待 200ms，成功构建后向旧进程组发 SIGINT，最多等 2 秒，再清理剩余进程。未确认退出时停止切换。编译失败保留仍在运行的旧程序。新程序启动失败不会回滚。Ctrl-C 退出并清理会话目录。

普通非交互式原生程序也可以使用。程序运行结束后打印退出码，下一次保存才会再次运行。请注意批处理程序每次运行都可能产生业务副作用。

## 参数和文件规则

下文假定已将当前 shell 中的 `RB` 设为本机文件路径，不需要修改 PATH。

```sh
RB=/Users/redon/Code/reblood/reblood
"$RB" --help
"$RB" --version
"$RB" --test
"$RB" --verbose --delay 300ms --ignore 'generated/**' --ignore 'tmp/**'
```

后两条分别是常驻命令，按 Ctrl-C 结束一条后再运行下一条。

|选项|行为|
|---|---|
|无参数|先监听再构建，调用目标目录的 blood build --dev，成功后运行独立文件|
|--entry demo.main|覆盖默认入口，名称替换为实际限定符号|
|--delay 300ms|仅非负整数加 ms 或 s。默认 200ms。0ms 不等待防抖，任务仍串行|
|--ignore 'generated/**'|可重复。按根相对路径使用官方 walk 的 Git 忽略语法，外层引号防止 shell 展开|
|-- ARGS...|后续参数逐个传给应用|
|--test|立即执行 blood test，失败后继续监听，不启动应用；不能与 --entry 或 -- 合用|
|--verbose|记录初始任务、变更路径和耗时|
|--no-color|工具日志始终为纯文本；本选项、NO_COLOR 存在或 stderr 非终端时也将 --no-color 传给 Blood，不改变应用参数|
|--help、--version|项目外也能执行，不构建|

- 从启动目录递归监听。跳过 .git、.blood、ReBlood 会话产物目录，不跟随目录符号链接。每个会话有单独的临时目录，保留官方缓存。用户规则按根锚定，`*.blood` 仅匹配根文件，`**/*.blood` 匹配任意深度，`generated/**` 匹配根 generated 下的内容，`generated/` 排除该目录。
- 用户规则优先于根 package.blood、package.lock 和 .env。这三个文件优先于 .gitignore。相同内容的锁文件回写不触发；内容变化会触发，构建时改写成新内容可能产生一次追加任务。
- 其他 .blood 文件按根及逐层 .gitignore 判断。规则随事件重读，修改规则本身不会触发构建。允许 ! 否定，父目录整体被排除时需先恢复父目录。忽略只影响触发，官方编译器仍会按项目规则读取文件。
- 默认跳过 `*_tests.blood`、`*_spec.blood` 和 `tests.blood`。测试模式包含这些文件。内联测试仍属于普通源码。
- .env 变化会重新执行任务，ReBlood 不读取、注入或打印其中的值。应用自己读文件才能得到新值，只读取父进程环境的程序不会自动更新。
- 同时最多运行一个构建或测试。期间的保存合并成一批。过期构建不会替换旧程序，切换期间再次保存则等待最新构建。程序已退出时不会自行反复启动。
- Ctrl-C 和 TERM 会取消任务并清理受管组。直接启动的应用和官方 CLI 分别拥有独立进程组。官方 CLI 在收到 TERM 后有 2 秒清理子任务。对主动脱离进程组的守护进程无法保证回收。Linux arm64、x86_64 已复验官方测试进程，Docker 需使用能回收孤儿进程的 init，见 [Linux 验证](linux.md)。

## 重新构建和验证

```sh
cd /Users/redon/Code/reblood
blood build -o ./reblood
blood test
blood lint
bash tests/local.sh
bash tests/features.sh
bash tests/lifecycle.sh
bash prototypes/run.sh "$PWD/reblood"
bash prototypes/run.sh "$PWD/reblood" --stress
blood check
```

脚本使用 Bash、curl、ps 等系统工具与临时项目，压力测试还使用 lsof。最后两条 HTTP 实验须传绝对路径，省略路径会运行阶段 0 原型。先退出试用实例，再重新构建或卸载。卸载只需将 `/Users/redon/Code/reblood/reblood` 移到废纸篓，保留源码和官方 Blood 工具链。
