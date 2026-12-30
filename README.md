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
- [Quick start](#quick-start) · [Features](#features) · [Usage](#usage) · [Configuration](#configuration)
- [Update](#update) · [Uninstall](#uninstall) · [Q&A](#qa)

## Installation

Prebuilt binaries support macOS 15+ on Apple Silicon and Linux on x86_64 or arm64. Running your project requires `blood` on PATH.

### Homebrew

First-time installs must specify the repository URL because there is no separate `homebrew-renora` repo.

**macOS** · Apple Silicon

```sh
brew tap chanzhaoyu/renora https://github.com/Chanzhaoyu/reblood.git && \
  brew install --cask chanzhaoyu/renora/reblood
```

**Linux** · Homebrew needs GCC. On Ubuntu, install `build-essential` first.

```sh
brew tap chanzhaoyu/renora https://github.com/Chanzhaoyu/reblood.git && \
  brew install --formula chanzhaoyu/renora/reblood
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

## Features

- Build while the current app runs. Discard outdated builds after rapid edits.
- Respect nested `.gitignore` files and skip `node_modules` by default.
- Keep each session’s builds under `./tmp/` and clean them up on exit.

## Usage

```sh
reblood --test                         # Run tests on save
reblood --entry demo.main -- --port 8080  # Pass arguments after --
reblood --verbose                      # Show changes and timings
reblood --help                         # List all options
```

## Configuration

Run `reblood init` to create an optional `.reblood.toml`. For a web app, edit the generated `[watch]` section.

```toml
[watch]
delay = "200ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
```

Restart to apply changes. Use `reblood -c web.toml` to load a different file. [All settings](docs/usage.md)

## Update

```sh
reblood update
```

For a project install, use `./bin/reblood update`. On v0.1.0, rerun the installer or use [Homebrew upgrade](docs/install.md#homebrew).

## Uninstall

Stop the watcher with Ctrl-C, then run the following command.

```sh
reblood uninstall
```

For project installs, use `./bin/reblood uninstall`. Check the path and type `y` to confirm or press Enter to cancel. Use `--yes` to skip confirmation in scripts. Homebrew installs use `brew uninstall`.

**On v0.1.1 and earlier**, choose the command for your installation below.

| Installed via | Command |
| --- | --- |
| Homebrew on macOS | `brew uninstall --cask chanzhaoyu/renora/reblood` |
| Homebrew on Linux | `brew uninstall --formula chanzhaoyu/renora/reblood` |
| Shell or source, default directory | `unlink "$HOME/.local/bin/reblood"` |
| Project | `unlink ./bin/reblood` from the project root |
| Manual download or custom directory | `unlink /path/to/reblood` using the actual executable path |

These commands keep your project and `.reblood.toml`. If no other tools use this tap, you can also run `brew untap chanzhaoyu/renora`.

## Q&A

**Where is ReBlood installed?** Run `command -v reblood` to find the copy on PATH. For a project install, check `./bin/reblood`.

**Will my browser refresh?** ReBlood restarts the server. Refresh your browser to see the changes.

[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT license](LICENSE)
