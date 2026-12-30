# 🩸 ReBlood - Live reload for Blood apps

[![Release](https://img.shields.io/github/v/release/Chanzhaoyu/reblood)](https://github.com/Chanzhaoyu/reblood/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Chanzhaoyu/reblood/total)](https://github.com/Chanzhaoyu/reblood/releases)
[![CI](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

**English** | [简体中文](README.zh-CN.md)

Run `reblood` in a [Blood](https://blood-lang.org/) project. Save a file to rebuild and restart your app. If compilation fails, the previous build keeps serving requests.

![The HTTP server keeps responding through a compile error and reloads after the fix.](docs/assets/demo.gif)

## Contents

- [Installation](#installation) · [Homebrew](#homebrew) · [Shell](#shell) · [Project](#project) · [Releases](#releases)
- [Quick start](#quick-start) · [Performance](#performance) · [Features](#features) · [Usage](#usage) · [Configuration](#configuration)
- [Update](#update) · [Uninstall](#uninstall) · [Q&A](#qa)

## Installation

Prebuilt binaries support macOS 15+ on Apple Silicon and Linux on x86_64 or arm64. Running your project requires `blood` on PATH.

### Homebrew

**macOS** · Apple Silicon

```sh
brew install --cask chanzhaoyu/tap/reblood
```

**Linux** · Homebrew needs GCC. On Ubuntu, install `build-essential` first.

```sh
brew install --formula chanzhaoyu/tap/reblood
```

### Shell

Install for the current user on macOS or Linux.

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

### Project

Run from your app directory. Use `./bin/reblood` in place of `reblood` below.

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh -s -- --project
./bin/reblood
```

### Releases

[Download a binary](https://github.com/Chanzhaoyu/reblood/releases/latest) · [Verify checksums or build from source](docs/install.md)

## Quick start

Run this in the directory containing `package.blood`.

```sh
reblood
```

Save a `.blood` file to reload. Press Ctrl-C to stop.

## Performance

On a short URL service, the median time from saving a file to receiving the new server’s HTTP response fell from **1.60 s to 276 ms** for an unchanged save. Changing the response body still took about **1.74 s**.

| Edit | Before · 200 ms debounce | v0.1.7 · 50 ms debounce | Change in median time |
| --- | ---: | ---: | ---: |
| Save unchanged | 1,598 ms | **276 ms** | 83% less |
| Add a comment | 1,450 ms | **487 ms** | 66% less |
| Change the homepage response | 1,738 ms | 1,747 ms | 0.5% more |

ReBlood now builds to a stable path within each session so Blood can reuse cached output. Changes that produced a new executable still incurred compile and startup costs.

Measured on an Apple M1 running macOS 27.2.1 and Blood 0.0.26. Both ReBlood builds used release mode and ran `blood build --dev`. Each column covers 4 unchanged saves, 4 comment edits and 12 response edits after warm-up. [All 47 measurements](docs/reload-v0.1.7.csv) include 7 additional runs with the new version at 200 ms. The baseline was [046684a](https://github.com/Chanzhaoyu/reblood/commit/046684ae4092abf0820d9431731ae5f6188b6b47).

## Features

- Reuse one output path per session so Blood can reuse cached builds. Keep a separate copy for rollback.
- Build while the current app runs. Discard outdated builds after rapid edits.
- If a replacement cannot start or fails within 500 ms, try the previous build once with the same arguments.
- Respect nested `.gitignore` files and skip `node_modules` by default.
- Keep each session’s builds under `./tmp/` and clean them up on exit.

## Usage

```sh
reblood --test                         # Run tests on save
reblood --entry demo.main -- --port 8080  # Pass arguments after --
reblood --verbose                      # Show wait, snapshot, build and switch times
reblood --help                         # List all options
```

## Configuration

Run `reblood init` to create an optional `.reblood.toml`. For a web app, edit the generated `[watch]` section.

```toml
[watch]
delay = "50ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
```

The default debounce is 50 ms. Existing settings take precedence. Restart to apply changes. Use `reblood -c web.toml` to load a different file. [All settings](docs/usage.md)

## Update

```sh
reblood update
```

For a project install, use `./bin/reblood update`. For Homebrew installs, the `brew` on PATH must manage the installation. Standalone updates stop if the executable has been replaced during download. On v0.1.0, rerun the installer or use [Homebrew upgrade](docs/install.md#homebrew).

## Uninstall

Stop the watcher with Ctrl-C, then run the following command.

```sh
reblood uninstall
```

For project installs, use `./bin/reblood uninstall`. Check the path and type `y` to confirm or press Enter to cancel. Use `--yes` to skip confirmation in scripts. Homebrew installs use `brew uninstall`.

**On v0.1.1 and earlier**, choose the command for your installation below.

| Installed via | Command |
| --- | --- |
| Homebrew on macOS | `brew uninstall --cask chanzhaoyu/tap/reblood` |
| Homebrew on Linux | `brew uninstall --formula chanzhaoyu/tap/reblood` |
| Shell or source, default directory | `unlink "$HOME/.local/bin/reblood"` |
| Project | `unlink ./bin/reblood` from the project root |
| Manual download or custom directory | `unlink /path/to/reblood` using the actual executable path |

These commands keep your project and `.reblood.toml`. If no other tools use this tap, you can also run `brew untap chanzhaoyu/tap`.

## Q&A

**Where is ReBlood installed?** Run `command -v reblood` to find the copy on PATH. For a project install, check `./bin/reblood`.

**Will my browser refresh?** ReBlood restarts the server. Refresh your browser to see the changes.

[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT license](LICENSE)
