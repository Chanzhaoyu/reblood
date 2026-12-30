# ReBlood

[English](README.md) · [演示](docs/assets/demo.gif) · [MIT](LICENSE)

[Blood](https://blood-lang.org/) 开发热重载工具。保存后自动构建，编译失败时旧进程继续运行。

## 安装

支持 macOS 15+ arm64、Linux arm64 和 x86_64。可从 [GitHub Releases](https://github.com/Chanzhaoyu/reblood/releases/latest) 下载压缩包，或选择以下一种安装方式。运行应用需要在 PATH 中提供 `blood`。

### Shell · `~/.local/bin`

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

### 当前项目 · `./bin`

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh -s -- --project
./bin/reblood
```

### Homebrew

Linux 上 Homebrew 需要 GCC。Ubuntu 可先安装 `build-essential`。

```sh
brew tap chanzhaoyu/reblood https://github.com/Chanzhaoyu/reblood.git
if [ "$(uname -s)" = Darwin ]; then
  brew install --cask chanzhaoyu/reblood/reblood
else
  brew install --formula chanzhaoyu/reblood/reblood
fi
```

### [源码安装](docs/install.md)

在 ReBlood 源码目录执行。需要 Blood 0.0.26 和 Clang 16+。

```sh
sh install.sh --source
export PATH="$HOME/.local/bin:$PATH"
```

## 快速开始

在包含 `package.blood` 的目录运行。

```sh
reblood
```

按 Ctrl-C 退出，自动清理 `./tmp/` 下本次运行的文件。Blood 的共享缓存保留。

```sh
reblood --test
reblood --entry demo.main -- --port 8080
reblood --delay 300ms --ignore 'generated/**' --include-ext html
reblood --help
```

## 配置

无需配置即可运行。用 `reblood init` 生成 `.reblood.toml`。Web 项目可以这样写。

```toml
tmp_dir = "tmp"

[build]
args = ["--port", "8080"]

[watch]
delay = "200ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
ignore = ["generated/**"]

[log]
verbose = true
```

默认跳过任意层级的 `node_modules`。修改配置后重启生效。用 `reblood -c web.toml` 指定其他文件。

[完整参数与监听规则](docs/usage.md) · [参与开发](CONTRIBUTING.md) · [更新日志](CHANGELOG.md)
