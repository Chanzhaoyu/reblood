# 🩸 ReBlood - Blood 应用热重载

[![最新版本](https://img.shields.io/github/v/release/Chanzhaoyu/reblood)](https://github.com/Chanzhaoyu/reblood/releases/latest)
[![下载量](https://img.shields.io/github/downloads/Chanzhaoyu/reblood/total)](https://github.com/Chanzhaoyu/reblood/releases)
[![CI](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml)
[![许可证](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[English](README.md) | **简体中文**

ReBlood 监听 [Blood](https://blood-lang.org/) 项目的文件变化。保存后自动构建，构建成功后重启应用。编译失败时，旧进程继续运行。

![编译出错时 HTTP 服务仍可访问，修复后自动重载。](docs/assets/demo.gif)

## 目录

- [安装](#安装)
- [快速开始](#快速开始) · [重载性能](#重载性能) · [特性](#特性) · [用法](#用法) · [配置](#配置)
- [更新](#更新) · [卸载](#卸载) · [常见问题](#常见问题)

## 安装

ReBlood 需要在 `PATH` 中找到 `blood`。预编译包支持 macOS 15 及以上的 Apple Silicon 机型，以及 Linux x86_64 和 arm64。[原生 Windows 10/11 x86-64](docs/install.md#windows) 支持处于实验阶段。可从[发布页](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.8)下载 `reblood-0.1.8-windows-x86_64.tar.gz`。Windows 用户需退出 ReBlood，再手动替换或删除 `reblood.exe` 来更新或卸载。

- [Homebrew 安装](docs/install.md#homebrew)
- [脚本安装与项目内安装](docs/install.md#shell)
- [下载发布包](https://github.com/Chanzhaoyu/reblood/releases/latest)与[校验文件](docs/install.md#releases--发布包)
- [从源码构建](docs/install.md#source--源码)

## 快速开始

在包含 `package.blood` 的目录运行以下命令。

```sh
reblood
```

保存 `.blood` 文件即可重载，按 Ctrl-C 停止。

## 重载性能

下表为保存文件到收到重启后应用首次 HTTP 响应的耗时中位数，包含防抖、编译和启动时间。

| 操作 | 基线（防抖 200 毫秒） | v0.1.7（防抖 50 毫秒） | 每版测试次数 |
| --- | ---: | ---: | ---: |
| 原样保存 | 1,598 毫秒 | 276 毫秒 | 4 |
| 添加注释 | 1,450 毫秒 | 487 毫秒 | 4 |
| 修改 HTTP 响应内容 | 1,738 毫秒 | 1,747 毫秒 | 12 |

两个版本均在 macOS arm64 上使用 Blood 0.0.26 执行 `blood build --dev`。耗时下降主要集中在可复用缓存的场景。修改响应内容时，两版耗时接近。

[原始记录](docs/reload-v0.1.7.csv)包含表中的 40 次测试和新版使用 200 毫秒防抖的 7 次对照测试。基线提交为 `046684a`。

## 特性

- 每次会话固定构建输出路径，便于 Blood 复用缓存。重新构建前单独保存当前版本用于回退。
- 构建时旧进程继续运行。连续保存时自动丢弃过期的构建产物。
- 新程序无法启动或在启动后 500 毫秒内异常退出时，使用原参数尝试重启上一版一次。
- 遵循各级 `.gitignore` 规则，默认跳过 `node_modules`。
- 每次运行在 `./tmp/` 下创建独立目录，退出时自动清理。

## 用法

```sh
reblood --test                            # 保存后运行测试
reblood --entry demo.main -- --port 8080  # 将 -- 后的参数传给应用
reblood --verbose                         # 查看等待、快照、构建和进程切换耗时
reblood --help                            # 查看全部选项
```

## 配置

无需配置即可启动。运行 `reblood init` 生成 `.reblood.toml`。Web 项目可以修改其中的 `[watch]` 段。

```toml
[watch]
delay = "50ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
```

默认防抖为 50 毫秒，已有配置中的显式设置仍然生效。修改后重启生效。用 `reblood -c web.toml` 指定其他文件。[完整配置](docs/usage.md)

## 更新

```sh
reblood update
```

项目内安装用 `./bin/reblood update`。Homebrew 安装需使用管理该程序的 `brew`。独立安装若在下载期间检测到原程序被替换，会取消更新。v0.1.0 用户请重新运行安装脚本或使用 [Homebrew 升级](docs/install.md#homebrew)。

## 卸载

先按 Ctrl-C 停止监听，再运行以下命令。

```sh
reblood uninstall
```

项目内安装用 `./bin/reblood uninstall`。确认屏幕上的路径后输入 `y`，直接回车取消。自动化脚本可用 `--yes` 跳过确认。Homebrew 安装会调用 `brew uninstall`。

**v0.1.1 及更早版本**尚无此命令，请按安装方式只选一条命令。

| 安装方式 | 卸载命令 |
| --- | --- |
| macOS Homebrew | `brew uninstall --cask reblood` |
| Linux Homebrew | `brew uninstall --formula reblood` |
| Shell 或源码安装到默认目录 | `unlink "$HOME/.local/bin/reblood"` |
| 项目内安装 | 在项目根目录执行 `unlink ./bin/reblood` |
| 手动下载或自定义目录 | 把 `unlink /path/to/reblood` 中的路径换成实际程序路径 |

以上命令会保留项目和 `.reblood.toml`。

## 常见问题

**怎么确认安装位置？** 用 `command -v reblood` 查看 PATH 中的程序路径。项目内安装则检查 `./bin/reblood`。

**浏览器会自动刷新吗？** ReBlood 会重启服务，页面需要手动刷新。

[参与开发](CONTRIBUTING.md) · [更新日志](CHANGELOG.md) · [MIT 许可证](LICENSE)
