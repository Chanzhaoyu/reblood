# Changelog

## [0.1.0](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.0)

### Added

- Generate grouped `.reblood.toml` settings from runtime defaults and accept legacy flat keys.
- Package a version-pinned shell installer and Homebrew formula with each release.
- Generate `.reblood.toml` with `reblood init`, select a file with `-c`, and watch extra extensions. Skip `node_modules` by default.
- Store temporary builds under the project’s `tmp/` directory and install from source with `--source` or `--source --project`.
- Run native Blood applications on save, with a 200 ms default delay and optional entry and application arguments.
- Build in a private session directory while the current process runs. Keep the current process on compilation failure and discard outdated builds.
- Watch nested directories and atomic saves. Apply root-relative exclusions, nested Git ignore rules, and separate rules for tests, manifests, the lock file, and `.env`.
- Run tests independently with `--test`. Report change triggers and elapsed time with `--verbose`.
- Stop managed process groups on restart and exit. Allow two seconds for the old application to handle SIGINT.
- Prepare separate native release archives for macOS arm64, Linux arm64, and Linux x86_64. Each contains one executable for that platform and the license. A shared checksum list and installer select only the matching host archive.
- Document the [English](README.md) and [Chinese](README.zh-CN.md) workflows with a [recorded HTTP demo](docs/assets/demo.txt).

### Fixed during development

- Keep accepting file events while the old application exits. A newer save can supersede the pending executable.
- Give the official CLI time to terminate native test runners before forced cleanup. The lifecycle test checks the runner PID separately.
- Retry process group checks during teardown. Start a replacement only after the operating system confirms that the old group is gone.

### Verification

The [macOS arm64 run](docs/1b.md) covered compiler errors, port conflicts, concurrent saves, and worker cleanup. The [stress run](docs/stress-macos-arm64.txt) completed 100 consecutive HTTP restarts. Linux arm64 and x86_64 also passed the [same checks and stress test](docs/linux.md) in Ubuntu 24.04 containers. The x86_64 container used Rosetta translation. Final native archives passed checksum, upgrade, failure-retention, uninstall, and installed-binary HTTP reload rehearsals on all three targets. Linux verification also triggers a real inotify queue overflow, checks recovery to the latest saved source, and injects a fatal watcher read error to verify explicit failure and cleanup. A new release candidate passed ten additional complete HTTP reload runs without a forced normal-process cleanup. The first hosted CI run passed on native Linux x86_64, Linux arm64, and macOS arm64 runners at commit `3a368cd`, including the full checks, archive installation rehearsals, and Linux fault injection.
