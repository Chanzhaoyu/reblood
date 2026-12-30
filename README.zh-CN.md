# ReBlood

[Blood](https://blood-lang.org/) 热重载工具。保存后自动构建，编译失败时旧进程继续运行。

[English](README.md) · [演示](docs/assets/demo.gif) · [下载](https://github.com/Chanzhaoyu/reblood/releases/latest)

## 安装

### macOS · Apple Silicon，macOS 15 及以上

```sh
brew tap chanzhaoyu/renora https://github.com/Chanzhaoyu/reblood.git
brew install --cask chanzhaoyu/renora/reblood
```

Intel Mac 暂无预编译包。

### Linux · x86_64 和 arm64

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

支持的 Mac 也可使用此脚本。[项目级安装、Linux Homebrew 与源码安装](docs/install.md)

## 快速开始

确认终端能运行 `blood`，在包含 `package.blood` 的目录执行以下命令。保存源码即可重载，按 Ctrl-C 停止。

```sh
reblood
```

```sh
reblood --test                     # 保存后运行测试
reblood -- --port 8080             # 向应用传递参数
reblood -c web.toml                # 指定配置文件
```

## 配置

开箱即用。需要自定义时运行 `reblood init` 生成 `.reblood.toml`。Web 项目可以修改其中的 `[watch]` 段。

```toml
[watch]
delay = "200ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
```

修改后重启生效。[完整配置](docs/usage.md)

## 更新

运行 `reblood update`，项目内安装则用 `./bin/reblood update`。v0.1.0 用户请重新执行安装脚本或使用 [Homebrew 升级](docs/install.md#homebrew)。

[参与开发](CONTRIBUTING.md) · [更新日志](CHANGELOG.md) · [MIT](LICENSE)
