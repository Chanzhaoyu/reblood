# ReBlood

[简体中文](README.zh-CN.md) · [Demo](docs/assets/demo.gif) · [MIT](LICENSE)

Live reload for [Blood](https://blood-lang.org/). Save to rebuild. If compilation fails, the current app keeps running.

## Install

From a ReBlood checkout, with Blood 0.0.26 and Clang 16+ on macOS 15+ arm64 or Linux arm64/x86_64:

```sh
sh install.sh --source
export PATH="$HOME/.local/bin:$PATH"
```

[Source install and uninstall](docs/install.md) · [GitHub Releases](https://github.com/Chanzhaoyu/reblood/releases)

Download the archive for your platform or choose one of these methods.

### Shell · `~/.local/bin`

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

### Project · `./bin`

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh -s -- --project
./bin/reblood
```

### Homebrew

```sh
brew tap chanzhaoyu/reblood https://github.com/Chanzhaoyu/reblood.git
if [ "$(uname -s)" = Darwin ]; then
  brew install --cask chanzhaoyu/reblood/reblood
else
  brew install --formula chanzhaoyu/reblood/reblood
fi
```

## Quick start

In the directory with `package.blood`, run:

```sh
reblood
```

Press Ctrl-C to stop. ReBlood removes its session files under `./tmp/` and leaves Blood's shared cache alone.

```sh
reblood --test
reblood --entry demo.main -- --port 8080
reblood --delay 300ms --ignore 'generated/**' --include-ext html
reblood --help
```

## Configuration

`reblood init` creates an optional `.reblood.toml`. For a web project:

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

ReBlood skips `node_modules` at any depth by default. Restart to apply edits. Use `reblood -c web.toml` for a different file.

[All settings and watch rules](docs/usage.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)
