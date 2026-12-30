# Changelog

## [0.1.5](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.5)

- Run `brew update` before `brew upgrade` during `reblood update` for Homebrew installations so local tap caches stay current.

## [0.1.4](https://github.com/Chanzhaoyu/reblood/releases/tag/v0.1.4)

- Switch Homebrew distribution to the dedicated `Chanzhaoyu/homebrew-tap` repository so users can install with `brew install --cask chanzhaoyu/tap/reblood` (macOS) or `brew install --formula chanzhaoyu/tap/reblood` (Linux) without a separate `brew tap` step.
- Update the release workflow to automatically sync `Formula/reblood.rb` and `Casks/reblood.rb` to `Chanzhaoyu/homebrew-tap`.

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
