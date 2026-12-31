# 🩸 ReBlood - Live reload for Blood apps

[![Release](https://img.shields.io/github/v/release/Chanzhaoyu/reblood)](https://github.com/Chanzhaoyu/reblood/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Chanzhaoyu/reblood/total)](https://github.com/Chanzhaoyu/reblood/releases)
[![CI](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

**English** | [简体中文](README.zh-CN.md)

ReBlood watches [Blood](https://blood-lang.org/) projects and rebuilds the application on save. A successful build restarts the application. If compilation fails, the previous process keeps running.

![The HTTP server keeps responding through a compile error and reloads after the fix.](docs/assets/demo.gif)

## Contents

- [Installation](#installation)
- [Quick start](#quick-start) · [Performance](#performance) · [Features](#features) · [Usage](#usage) · [Configuration](#configuration)
- [Update](#update) · [Uninstall](#uninstall) · [Q&A](#qa)

## Installation

ReBlood requires `blood` on `PATH`. Prebuilt binaries are available for macOS 15+ on Apple Silicon and Linux on x86_64 or arm64. [Native Windows 10/11 x86-64](docs/install.md#windows) support is experimental. Download `reblood-0.1.8-windows-x86_64.tar.gz` from [Releases](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.8). On Windows, exit ReBlood and replace or delete `reblood.exe` manually to update or uninstall.

- [Homebrew installation](docs/install.md#homebrew)
- [Shell installer and project-local installation](docs/install.md#shell)
- [Release downloads](https://github.com/Chanzhaoyu/reblood/releases/latest) and [checksum verification](docs/install.md#releases--发布包)
- [Build from source](docs/install.md#source--源码)

## Quick start

Run this in the directory containing `package.blood`.

```sh
reblood
```

Save a `.blood` file to reload. Press Ctrl-C to stop.

## Performance

The table shows median time from saving a file to receiving the first HTTP response from the restarted application. It includes debounce, compilation and startup.

| Edit | Baseline (200 ms debounce) | v0.1.7 (50 ms debounce) | Runs per build |
| --- | ---: | ---: | ---: |
| Save without changes | 1,598 ms | 276 ms | 4 |
| Add a comment | 1,450 ms | 487 ms | 4 |
| Change the HTTP response body | 1,738 ms | 1,747 ms | 12 |

Both builds used `blood build --dev` with Blood 0.0.26 on macOS arm64. The largest reductions occurred when Blood could reuse cached output. Response body edits showed little change.

[Raw measurements](docs/reload-v0.1.7.csv) include the 40 runs above and 7 additional runs with v0.1.7 at 200 ms. The baseline was commit `046684a`.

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

For v0.1.1 and earlier, use the command for the installation method.

| Installed via | Command |
| --- | --- |
| Homebrew on macOS | `brew uninstall --cask reblood` |
| Homebrew on Linux | `brew uninstall --formula reblood` |
| Shell or source, default directory | `unlink "$HOME/.local/bin/reblood"` |
| Project | `unlink ./bin/reblood` from the project root |
| Manual download or custom directory | `unlink /path/to/reblood` using the actual executable path |

Uninstalling leaves the project and `.reblood.toml` intact.

## Q&A

**Where is ReBlood installed?** Run `command -v reblood` to find the copy on PATH. For a project install, check `./bin/reblood`.

**Does ReBlood refresh the browser?** ReBlood restarts the server. Browser refresh is manual.

[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT license](LICENSE)
