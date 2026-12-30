# ReBlood

Live reload for [Blood](https://blood-lang.org/). Save to rebuild. If compilation fails, the current app keeps running.

[简体中文](README.zh-CN.md) · [Demo](docs/assets/demo.gif) · [Releases](https://github.com/Chanzhaoyu/reblood/releases/latest)

## Install

### macOS · Apple Silicon, macOS 15+

```sh
brew tap chanzhaoyu/renora https://github.com/Chanzhaoyu/reblood.git
brew install --cask chanzhaoyu/renora/reblood
```

Intel Macs have no prebuilt package.

### Linux · x86_64 and arm64

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

The script also works on supported Macs. [Project install, Linux Homebrew and source builds](docs/install.md)

## Quick start

With `blood` on PATH, run this next to `package.blood` and save a source file. Press Ctrl-C to stop.

```sh
reblood
```

```sh
reblood --test                     # Run tests on save
reblood -- --port 8080             # Pass arguments to your app
reblood -c web.toml                # Load a specific config
```

## Configuration

Run `reblood init` to create an optional `.reblood.toml`. To watch web assets, edit its `[watch]` section.

```toml
[watch]
delay = "200ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
```

Restart to apply changes. [All settings](docs/usage.md)

## Update

Run `reblood update` or `./bin/reblood update` for a project install. On v0.1.0, rerun the installer or use [Homebrew upgrade](docs/install.md#homebrew).

[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT](LICENSE)
