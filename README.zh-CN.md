# 🩸 ReBlood - Blood 应用热重载

[![最新版本](https://img.shields.io/github/v/release/Chanzhaoyu/reblood)](https://github.com/Chanzhaoyu/reblood/releases/latest)
[![下载量](https://img.shields.io/github/downloads/Chanzhaoyu/reblood/total)](https://github.com/Chanzhaoyu/reblood/releases)
[![CI](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml)
[![许可证](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[English](README.md) | **简体中文**

在 [Blood](https://blood-lang.org/) 项目中运行 `reblood`，保存文件后自动构建并重启应用。编译失败时，旧进程继续响应请求。

![编译出错时 HTTP 服务仍可访问，修复后自动重载。](docs/assets/demo.gif)

## 目录

- [安装](#安装) · [Homebrew](#homebrew) · [Shell](#shell) · [项目内安装](#项目内安装) · [手动下载](#手动下载)
- [快速开始](#快速开始) · [特性](#特性) · [用法](#用法) · [配置](#配置)
- [更新](#更新) · [卸载](#卸载) · [常见问题](#常见问题)

## 安装

预编译包支持 macOS 15 及以上的 Apple Silicon 机型，以及 Linux x86_64 和 arm64。运行项目需要终端能找到 `blood`。

### Homebrew

首次安装必须带仓库 URL，因为目前没有独立的 `homebrew-renora` 仓库。

**macOS** · Apple Silicon

```sh
brew tap chanzhaoyu/renora https://github.com/Chanzhaoyu/reblood.git && \
  brew install --cask chanzhaoyu/renora/reblood
```

**Linux** · Homebrew 需要 GCC，Ubuntu 可先安装 `build-essential`。

```sh
brew tap chanzhaoyu/renora https://github.com/Chanzhaoyu/reblood.git && \
  brew install --formula chanzhaoyu/renora/reblood
```

### Shell

在 macOS 或 Linux 上安装到当前用户目录。

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

### 项目内安装

在应用目录执行。后续命令中的 `reblood` 换成 `./bin/reblood`。

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh -s -- --project
./bin/reblood
```

### 手动下载

[下载预编译包](https://github.com/Chanzhaoyu/reblood/releases/latest) · [校验文件或从源码构建](docs/install.md)

## 快速开始

在包含 `package.blood` 的目录运行以下命令。

```sh
reblood
```

保存 `.blood` 文件即可重载，按 Ctrl-C 停止。

## 特性

- 构建时旧进程继续运行。连续保存时自动丢弃过期的构建产物。
- 遵循各级 `.gitignore` 规则，默认跳过 `node_modules`。
- 每次运行在 `./tmp/` 下创建独立目录，退出时自动清理。

## 用法

```sh
reblood --test                            # 保存后运行测试
reblood --entry demo.main -- --port 8080  # 将 -- 后的参数传给应用
reblood --verbose                         # 查看触发文件与耗时
reblood --help                            # 查看全部选项
```

## 配置

无需配置即可启动。运行 `reblood init` 生成 `.reblood.toml`。Web 项目可以修改其中的 `[watch]` 段。

```toml
[watch]
delay = "200ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
```

修改后重启生效。用 `reblood -c web.toml` 指定其他文件。[完整配置](docs/usage.md)

## 更新

```sh
reblood update
```

项目内安装用 `./bin/reblood update`。v0.1.0 用户请重新运行安装脚本或使用 [Homebrew 升级](docs/install.md#homebrew)。

## 卸载

先按 Ctrl-C 停止监听，再运行以下命令。

```sh
reblood uninstall
```

项目内安装用 `./bin/reblood uninstall`。确认屏幕上的路径后输入 `y`，直接回车取消。自动化脚本可用 `--yes` 跳过确认。Homebrew 安装会调用 `brew uninstall`。

**v0.1.1 及更早版本**尚无此命令，请按安装方式只选一条命令。

| 安装方式 | 卸载命令 |
| --- | --- |
| macOS Homebrew | `brew uninstall --cask chanzhaoyu/renora/reblood` |
| Linux Homebrew | `brew uninstall --formula chanzhaoyu/renora/reblood` |
| Shell 或源码安装到默认目录 | `unlink "$HOME/.local/bin/reblood"` |
| 项目内安装 | 在项目根目录执行 `unlink ./bin/reblood` |
| 手动下载或自定义目录 | 把 `unlink /path/to/reblood` 中的路径换成实际程序路径 |

以上命令会保留项目和 `.reblood.toml`。如果没有其他工具使用该 tap，还可以运行 `brew untap chanzhaoyu/renora`。

## 常见问题

**怎么确认安装位置？** 用 `command -v reblood` 查看 PATH 中的程序路径。项目内安装则检查 `./bin/reblood`。

**浏览器会自动刷新吗？** ReBlood 会重启服务，页面需要手动刷新。

[参与开发](CONTRIBUTING.md) · [更新日志](CHANGELOG.md) · [MIT 许可证](LICENSE)
