# ReBlood

This is a Blood package (`package.blood` + `.blood` files).
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).

## 项目约定

ReBlood 监听 Blood 项目的文件变化，调用官方工具链重新构建并重启应用，或重新运行测试。使用 `package.blood` 指定的 Blood 版本，在仓库根目录执行命令。非 Windows 的 ARM64 目标需要 Clang 18+ 或 Apple Clang 17+，其他目标需要 Clang 16+。

- `options.blood` 和 `config.blood` 处理命令行参数与 TOML 配置。`filter.blood` 和 `schedule.blood` 负责路径过滤与事件调度。
- `main.blood` 协调构建和应用切换，`process.blood` 管理子进程。构建失败时保持原应用运行，丢弃已经过时的构建结果。
- 用参数数组启动子进程，保留目标项目的工作目录、环境和工具链选择。只向当前会话管理的进程发送信号。
- 修改 CLI 时同步更新 `README.md`、`README.zh-CN.md` 和 `CHANGELOG.md`。更多开发与测试说明见 [CONTRIBUTING.md](CONTRIBUTING.md)。

## 发布

发布前将 `package.blood` 的 `version` 和 `main.blood` 的 `VERSION` 同步为 `X.Y.Z`。推送对应的 `vX.Y.Z` 标签会触发 [发布工作流](.github/workflows/release.yml)，自动为三个平台打包，校验通过后创建 GitHub Release。
