# 🩸 ReBlood - Blood 应用热重载

[![最新版本](https://img.shields.io/github/v/release/Chanzhaoyu/reblood)](https://github.com/Chanzhaoyu/reblood/releases/latest)
[![下载量](https://img.shields.io/github/downloads/Chanzhaoyu/reblood/total)](https://github.com/Chanzhaoyu/reblood/releases)
[![CI](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml)
[![许可证](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[English](README.md) | **简体中文**

保存 [Blood](https://blood-lang.org/) 代码，ReBlood 自动构建并重启应用。**编译出错时，上一版服务仍能响应请求。** 修好后再保存，ReBlood 就会切换到新版。

## 快速开始

如果项目已经能用 `blood build` 构建，就可以直接使用 ReBlood。无需修改 `package.blood` 或创建配置文件。

**macOS 15+（Apple Silicon）和 Linux（x86_64 / arm64）** 在包含 `package.blood` 的目录运行以下命令。只安装到项目的 `./bin`。

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh -s -- --project &&
  ./bin/reblood
```

**Windows 10/11 x86-64（实验性）** [下载 reblood.exe](https://github.com/Chanzhaoyu/reblood/releases/latest/download/reblood.exe)，放到 `package.blood` 所在目录，在 PowerShell 中运行即可。无需解压或设置 `PATH`。

```powershell
.\reblood.exe
```

<details>
<summary>也可以用 PowerShell 直接下载</summary>

```powershell
Invoke-WebRequest https://github.com/Chanzhaoyu/reblood/releases/latest/download/reblood.exe -OutFile .\reblood.exe
```

</details>

[Homebrew](#homebrew) · [用户级安装](#用户级安装) · [从源码安装](#从源码安装)

看到监听提示后，ReBlood 会自动构建并启动应用。改一行输出并保存，终端会再次显示构建和启动状态。如果是 Web 服务，刷新浏览器查看结果。按 Ctrl-C 停止。

![编译出错时 HTTP 服务仍可访问，修复后自动重载。](docs/assets/demo.gif)

## 常用命令

Windows 将命令中的 `./bin/reblood` 换成 `.\reblood.exe`。如果已装到 `PATH`，把下面的 `./bin/reblood` 换成 `reblood`。

| 任务 | 命令 |
| --- | --- |
| 检查项目、工具链和文件监听 | `./bin/reblood doctor` |
| 保存时只检查代码，不启动应用 | `./bin/reblood --check` |
| 限制单次构建时间为 60 秒 | `./bin/reblood --timeout 60s` |
| 监听指定目录中的项目 | `./bin/reblood -C path/to/project` |
| 自定义优雅关闭信号与超时（POSIX） | `./bin/reblood --stop-signal SIGTERM --stop-timeout 5s` |
| 从 `.env` 加载环境变量 | `./bin/reblood --env-file .env` |
| 重载前清屏（仅终端） | `./bin/reblood --clear` |
| 关闭死循环暂停保护 | `./bin/reblood --no-loop-guard` |
| 保存后运行测试 | `./bin/reblood --test` |
| 项目未声明入口时指定主函数 | `./bin/reblood --entry demo.main` |
| 把参数传给应用 | `./bin/reblood -- --port 8080` |
| 同时监听 HTML 和 CSS | `./bin/reblood --include-ext html --include-ext css` |
| 查看触发文件和构建耗时 | `./bin/reblood --verbose` |
| 查看全部选项 | `./bin/reblood --help` |

终端显示任务状态和耗时。检测到连续自动重载时会暂停 5 秒，保留待处理的修改。[超时与循环保护配置](docs/usage.md)

连续保存时，ReBlood 会丢弃过期的构建结果。新程序无法启动或在 500 毫秒内异常退出时，ReBlood 会用原参数尝试重启上一版一次。

ReBlood 的命令行提示统一使用英文。如果 Blood 拒绝自动选择旧版工具链，ReBlood 会显示最低版本要求并等待修改。可运行 `reblood doctor` 诊断。

## 其他安装方式

以下方式安装后，在项目根目录运行 `reblood` 即可。

### Homebrew

**macOS 15+ · Apple Silicon**

```sh
brew install --cask chanzhaoyu/tap/reblood
```

**Linux · x86_64 / arm64**（需要 GCC）

```sh
brew install --formula chanzhaoyu/tap/reblood
```

### 用户级安装

在 macOS 或 Linux 上安装到 `~/.local/bin`。若新终端找不到 `reblood`，将下面的 `export` 行加入 Shell 启动文件。

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

### 从源码安装

使用 Blood 0.0.30。在 macOS 和 Linux 上，ARM64 构建需要 Clang 18+ 或 Apple Clang 17+，x86-64 构建需要 Clang 16+。

```sh
git clone https://github.com/Chanzhaoyu/reblood.git
sh reblood/install.sh --source
export PATH="$HOME/.local/bin:$PATH"
```

[各平台发布包](https://github.com/Chanzhaoyu/reblood/releases/latest) · [SHA-256 校验清单](https://github.com/Chanzhaoyu/reblood/releases/latest/download/SHA256SUMS.txt) · [校验步骤](docs/install.md#releases--发布包)

## 可选配置

默认监听 Blood 源码、项目根目录的 `package.lock` 和 `.env`，遵循各级 `.gitignore`，跳过 `node_modules`。运行 `./bin/reblood init` 生成 `.reblood.toml`。例如，Web 项目可以修改其中的 `[watch]` 段。

```toml
[watch]
delay = "50ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
```

修改配置后重启 ReBlood。[全部配置和监听规则](docs/usage.md)

## 更新与卸载

在 macOS 和 Linux 上，用 `reblood update --check` 查看当前版本和最新版本，不执行安装。项目内安装用 `./bin/reblood update --check`。Homebrew 升级只刷新 `chanzhaoyu/tap`。

先按 Ctrl-C 停止监听。卸载会保留项目文件和 `.reblood.toml`。

| 安装方式 | 更新 | 卸载 |
| --- | --- | --- |
| macOS / Linux 项目内安装 | `./bin/reblood update` | `./bin/reblood uninstall` |
| macOS / Linux · `PATH` | `reblood update` | `reblood uninstall` |
| Windows | 手动替换 `reblood.exe` | 手动删除 `reblood.exe` |

[参与开发](CONTRIBUTING.md) · [更新日志](CHANGELOG.md) · [MIT 许可证](LICENSE)
