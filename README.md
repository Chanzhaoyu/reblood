# 🩸 ReBlood - Live reload for Blood apps

[![Release](https://img.shields.io/github/v/release/Chanzhaoyu/reblood)](https://github.com/Chanzhaoyu/reblood/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/Chanzhaoyu/reblood/total)](https://github.com/Chanzhaoyu/reblood/releases)
[![CI](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Chanzhaoyu/reblood/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

**English** | [简体中文](README.zh-CN.md)

Save a [Blood](https://blood-lang.org/) file and ReBlood rebuilds and restarts your app. **If compilation fails, your server keeps handling requests.** Fix the error and save again to switch to the new build.

## Quick start

If your project builds with `blood build`, you can use ReBlood without editing `package.blood` or creating a config file.

**macOS 15+ (Apple Silicon) and Linux (x86_64 / arm64)** — Run these commands next to `package.blood`. The installer puts ReBlood in the project’s `./bin` directory.

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh -s -- --project &&
  ./bin/reblood
```

**Windows 10/11 x86-64 (experimental)** — [Download reblood.exe](https://github.com/Chanzhaoyu/reblood/releases/latest/download/reblood.exe), save it next to `package.blood`, and run it in PowerShell. No extraction or `PATH` changes are needed.

```powershell
.\reblood.exe
```

<details>
<summary>Download with PowerShell</summary>

```powershell
Invoke-WebRequest https://github.com/Chanzhaoyu/reblood/releases/latest/download/reblood.exe -OutFile .\reblood.exe
```

</details>

[Homebrew](#homebrew) · [User install](#user-install) · [Build from source](#build-from-source)

When the watcher starts, ReBlood starts the first build and launches your app. Change a line of output and save. Look for the new build status and process ID in the terminal. For a web server, refresh your browser to see the change. Press Ctrl-C to stop.

![The HTTP server keeps responding through a compile error and reloads after the fix.](docs/assets/demo.gif)

## Common commands

On Windows, replace `./bin/reblood` with `.\reblood.exe`. If ReBlood is on your `PATH`, use `reblood` in place of `./bin/reblood`.

| Task | Command |
| --- | --- |
| Diagnose the project, compiler and file watcher | `./bin/reblood doctor` |
| Check on save without running the app | `./bin/reblood --check` |
| Limit each build to 60 seconds | `./bin/reblood --timeout 60s` |
| Watch a project in another directory | `./bin/reblood -C path/to/project` |
| Configure graceful stop signal and timeout (POSIX) | `./bin/reblood --stop-signal SIGTERM --stop-timeout 5s` |
| Load environment variables from `.env` | `./bin/reblood --env-file .env` |
| Clear terminal before reloads | `./bin/reblood --clear` |
| Disable reload loop pause | `./bin/reblood --no-loop-guard` |
| Run tests on save | `./bin/reblood --test` |
| Choose an entry point if the manifest omits one | `./bin/reblood --entry demo.main` |
| Pass arguments to your app | `./bin/reblood -- --port 8080` |
| Also watch HTML and CSS | `./bin/reblood --include-ext html --include-ext css` |
| Show changed files and build times | `./bin/reblood --verbose` |
| List all options | `./bin/reblood --help` |

The terminal shows job status and elapsed time. Rapid feedback loops trigger a five-second pause. [Timeout and loop settings](docs/usage.md)

ReBlood discards stale builds when you save several times in a row. If a new build fails to launch or exits with an error within 500 ms, ReBlood tries to restart the previous build once with the same arguments.

ReBlood prints CLI messages in English. If Blood rejects an old toolchain pin, ReBlood shows the required version and waits for edits. Run `reblood doctor` for diagnostics.

## More ways to install

After installing, run `reblood` from your project root.

### Homebrew

**macOS 15+ · Apple Silicon**

```sh
brew install --cask chanzhaoyu/tap/reblood
```

**Linux · x86_64 / arm64** (requires GCC)

```sh
brew install --formula chanzhaoyu/tap/reblood
```

### User install

Install to `~/.local/bin` on macOS or Linux. If new terminals cannot find `reblood`, add the `export` line to your shell profile.

```sh
curl -fsSL https://github.com/Chanzhaoyu/reblood/releases/latest/download/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
```

### Build from source

Use Blood 0.0.30. ARM64 builds on macOS and Linux require Clang 18+ or Apple Clang 17+. On x86-64, use Clang 16+.

```sh
git clone https://github.com/Chanzhaoyu/reblood.git
sh reblood/install.sh --source
export PATH="$HOME/.local/bin:$PATH"
```

[All downloads](https://github.com/Chanzhaoyu/reblood/releases/latest) · [SHA-256 checksums](https://github.com/Chanzhaoyu/reblood/releases/latest/download/SHA256SUMS.txt) · [Verification steps](docs/install.md#releases--发布包)

## Optional configuration

By default, ReBlood watches Blood sources, the root `package.lock` and `.env`. It respects nested `.gitignore` files and skips `node_modules`. Run `./bin/reblood init` to create `.reblood.toml`. For a web app, edit the generated `[watch]` section.

```toml
[watch]
delay = "50ms"
exclude_dir = ["node_modules", "dist"]
include_ext = ["html", "css", "js"]
```

Restart ReBlood after changing the config. [All settings and watch rules](docs/usage.md)

## Update and uninstall

On macOS and Linux, run `reblood update --check` to compare versions without installing anything. For a project install, use `./bin/reblood update --check`. Homebrew upgrades refresh only `chanzhaoyu/tap`.

Press Ctrl-C to stop the watcher first. Uninstalling preserves your project files and `.reblood.toml`.

| Installation | Update | Uninstall |
| --- | --- | --- |
| macOS / Linux project | `./bin/reblood update` | `./bin/reblood uninstall` |
| macOS / Linux · `PATH` | `reblood update` | `reblood uninstall` |
| Windows | Replace `reblood.exe` | Delete `reblood.exe` |

[Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT license](LICENSE)
