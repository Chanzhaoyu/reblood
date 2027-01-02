# Changelog

## [0.3.1](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.3.1)

- Fix Windows builds by guarding POSIX `Libc.poll` in manual restart input with `std.os.target() is .Windows` so it is pruned on Windows targets.

## [0.3.0](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.3.0)

- Defer Blood checkout pin conflict probing until a build, check or test fails, removing the extra pre-build subprocess from healthy runs (`reblood doctor` continues to probe upfront).
- Refactor the `watch_project` event loop into dedicated helpers for job exit, process handoff, output preparation and job startup.
- Add `--stop-timeout` / `[run] stop_timeout` (default `2s`) and `--stop-signal` / `[run] stop_signal` (`SIGINT` or `SIGTERM`, default `SIGINT`) for POSIX graceful shutdown.
- Add `--no-loop-guard` to override `watch.loop_guard` and `--clear` / `[log] clear` to clear interactive terminals before reloads.
- Add opt-in `--env-file` / `[run] env_file` support to parse and inject environment variables into the launched app without overriding existing environment variables.
- Add `-C` / `--dir` to run ReBlood against another project directory without changing the caller's working directory.
- Add manual restart by typing `rs` and Enter in interactive POSIX terminals.
- Refine interactive terminal output with bold status tags, dimmed details, subtle reload separators and OSC window titles (plain text remains unchanged when redirected or with `NO_COLOR`/`--no-color`).

## [0.2.1](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.2.1)

- Use English throughout ReBlood's CLI, including status lines, help, diagnostics and updates.
- Detect rejected Blood checkout pins before starting a build, check or test. Show the pinned version, minimum allowed version and recovery steps, and retry after edits.

## [0.2.0](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.2.0)

- Add `reblood doctor` to check the project toolchain, configuration, compiler, temporary directory and watcher. Use `--check` to run Blood checks on save.
- Add optional job timeouts and automatic throttling of rapid reload loops. Show status and elapsed time in interactive terminals.
- Read release versions from the manifest, validate release metadata and add HTTP latency and resource measurements.

## [0.1.10](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.10)

- Add `reblood update --check` on macOS and Linux to compare the installed version with the latest release without changing the installation.
- Refresh only `chanzhaoyu/tap` during Homebrew upgrades, preserve local changes and verify the installed version.

## [0.1.9](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.9)

- Upgrade the pinned Blood toolchain and first-party dependencies from 0.0.28 to 0.0.30. ARM64 builds on macOS and Linux now require Clang 18+ or Apple Clang 17+.
- Publish a standalone `reblood.exe` alongside the Windows archive and include its SHA-256 checksum.

## [0.1.8](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.8)

- Upgrade the pinned Blood toolchain and first-party dependencies from 0.0.26 to 0.0.28.

- Add experimental native Windows x86-64 support for watching projects, restarting apps and running tests. Windows uses a separate executable per build and terminates the managed Job Object on reload.
- Build and test a Windows archive in CI. Windows users update or uninstall manually.

## [0.1.7](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.7)

- Reuse a session-local output path for Blood's build cache and snapshot the running version for rollback. [Reload measurements](docs/reload-performance.md)
- Reduce the default save delay from 200 ms to 50 ms and shorten polling during builds and process switches. Explicit delays still apply.
- Show wait, snapshot, build, switch and total time to launch with `--verbose`.
- Build macOS ARM64 release archives on Linux with pinned Blood and Zig toolchains, removing the dependency on queued GitHub macOS runners.

## [0.1.6](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.6)

- Retry the previous executable once if a replacement cannot start or fails within the first 500 ms.
- Apply edited Git ignore rules to indexed paths and scan only newly visible directories.
- Generate the Homebrew cask from the commit that triggered the release.
- Refresh nested ignore rules when directories are removed and recreated. Reuse the rule cache to track directories.
- Check the Homebrew prefix before updating and stop a standalone update if another process replaced the executable during download.
- Use SHA-256 when only `shasum` is available. Reject extra release archives, modified licenses and installer drift.

## [0.1.5](https://github.com/Chanzhaoyu/reblood/tree/v0.1.5) (source tag only)

- Run `brew update` before `brew upgrade` during `reblood update` for Homebrew installations so local tap caches stay current.

## [0.1.4](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.4)

- Switch Homebrew distribution to the dedicated `Chanzhaoyu/homebrew-tap` repository so users can install with `brew install --cask chanzhaoyu/tap/reblood` (macOS) or `brew install --formula chanzhaoyu/tap/reblood` (Linux) without a separate `brew tap` step.
- Update the release workflow to automatically sync `Formula/reblood.rb` and `Casks/reblood.rb` to `Chanzhaoyu/homebrew-tap`.

## [0.1.3](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.3)

- Switch CLI messages to English and cache nested ignore rules.
- Force-stop unresponsive process groups after the shutdown deadline.

## [0.1.2](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.2)

- Add `reblood uninstall` with confirmation, Homebrew support and a `--yes` option for scripts.

## [0.1.1](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.1)

- Add `reblood update` for standalone binaries and Homebrew installations.
- Document macOS installation with the `chanzhaoyu/renora` tap and Linux installation with the shell script.
- Remove obsolete prototype tools and move HTTP and Linux watcher tests into `tests/`.

## [0.1.0](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.0)

- Rebuild on save and keep the running application when compilation fails.
- Run tests on save with `--test`.
- Generate `.reblood.toml` with `reblood init` and customize watch rules.
- Install from GitHub Releases, the shell installer, Homebrew or source.
