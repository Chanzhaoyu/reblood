# ReBlood

English · [简体中文](README.zh-CN.md)

ReBlood rebuilds native [Blood](https://blood-lang.org/) programs on save and keeps the current process running if compilation fails.

**Unofficial, early development.** Use it for local HTTP servers, workers, and non-interactive commands. Keep your existing compiler and project files. ReBlood needs no application dependency or configuration file.

![A syntax error leaves B running with PID 50883. After the fix, C answers on the same port.](docs/assets/demo.gif)

The left pane shows recorded terminal output. The right pane shows HTTP responses with the version and process ID. During the syntax error, **B still answered with PID 50883**. After the fix, C answered on the same port. [Read the transcript](docs/assets/demo.txt) or [repeat the demo](#repeat-the-demo).

## Start in 30 seconds

With ReBlood on your PATH, open the directory that contains your application's `package.blood`. Make sure its port is free. [Build and install locally](#install-from-source) if you need the executable.

```sh
reblood
```

1. Wait for `started` and the process ID. Check your application's logs or endpoint for readiness.
2. Save a source file. ReBlood waits 200 ms after the last change, then builds while the current process runs.
3. If compilation fails, fix the error and save again. A successful build replaces the old process.
4. Press **Ctrl-C** to stop the session, clean up managed processes, and remove temporary builds.

For a short command, ReBlood prints its exit status and waits for the next edit. Each rerun can repeat side effects.

## Install from source

The current source identifies itself as `0.1.0`. There is no published binary or package manager installation yet. Local release candidates for macOS arm64, Linux arm64, and Linux x86_64 have passed packaging and installation rehearsals. See the [release rehearsal](docs/release/README.md); remote installation remains unverified.

| Task | Requirements |
| --- | --- |
| Start an existing ReBlood binary | A matching OS and CPU. Help and version work without a Blood project or a separate language runtime. |
| Build or test your project | The official `blood` CLI on PATH, your project's toolchain, native build tools, and project dependencies. ReBlood runs Blood in the current directory and respects its workspace and environment. |
| Build ReBlood | [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26), Clang 16 or newer, and access to the locked official packages on the first build. The version pin belongs to ReBlood. |

**Verified** on macOS 27.2.1 arm64 with Blood 0.0.26 and Apple Clang 21, and on Linux arm64 and x86_64 with Blood 0.0.26 and Clang 18.1.3. The local Linux runs used Ubuntu 24.04 containers on Docker Desktop 29.6.2. The local x86_64 container ran through Rosetta translation on Apple silicon. The same checks later passed [GitHub-hosted CI](docs/hosted-ci.md) on native Linux x86_64, Linux arm64, and macOS arm64 runners. [macOS acceptance](docs/1b.md) · [Linux checks](docs/linux.md) · [macOS stress run](docs/stress-macos-arm64.txt)

In the ReBlood source directory, run the following commands.

```sh
blood build -o ./reblood
./reblood --version
```

To skip installation, invoke the resulting executable by its absolute path in your project. To install for your user, first check that the destination is safe to overwrite.

```sh
mkdir -p "$HOME/.local/bin"
install -m 755 ./reblood "$HOME/.local/bin/reblood"
export PATH="$HOME/.local/bin:$PATH"
reblood --version
reblood --help
```

The PATH change lasts for this shell. To keep it, add the export line to your shell profile.

To uninstall this copy, stop ReBlood and remove the installed file. Remove the PATH line only if you added it solely for ReBlood.

```sh
unlink "$HOME/.local/bin/reblood"
```

## Run a program or tests

Run one example at a time. Replace `demo.main` and the application arguments with your own. The first example assumes the application accepts a port option.

```sh
reblood --entry demo.main -- --port 8080
```

```sh
reblood --delay 300ms --ignore 'generated/**' --ignore 'tmp/**' --verbose --no-color
```

```sh
reblood --test
```

| Option | Behavior |
| --- | --- |
| No options | Watch first, then build the manifest entry in development mode and launch the executable. |
| `--entry NAME` | Use a qualified Blood entry such as `demo.main`. |
| `--delay TIME` | Use a nonnegative integer with `ms` or `s`. Default is `200ms`. With `0ms`, jobs still run one at a time. |
| `--ignore GLOB` | Exclude a root-relative pattern. Repeat for more patterns. Quote globs to prevent shell expansion. |
| `-- ARGS...` | Pass the remaining arguments directly to the program, including empty strings. |
| `--test` | Run `blood test` immediately and after changes. Keep watching after failure. Starts no application. Incompatible with `--entry` and `--`. |
| `--verbose` | Show triggers and elapsed build or test time. |
| `--no-color` | Keep diagnostics plain. ReBlood also requests plain compiler output when `NO_COLOR` is set or stderr is redirected. The application controls its own colors. |
| `--help`, `--version` | Print help or version and exit without building. |

### Which saves count?

ReBlood watches the directory where you start it, including new subdirectories. It skips directory symlinks. The first matching rule wins.

1. Skip `.git/`, `.blood/`, and ReBlood session directories.
2. Apply your exclusions. The pattern `generated/**` covers the root's generated tree. Use `**/*.blood` for Blood files at any depth.
3. Watch the root `package.blood`, `package.lock`, and `.env` even if Git ignores them. Rewriting an unchanged lock file has no effect.
4. Apply nested `.gitignore` rules, including `!` exceptions. Rules refresh on the next file event. Editing an ignore file alone does not rebuild.
5. Watch other `.blood` files. Only test mode includes `*_tests.blood`, `*_spec.blood`, and `tests.blood`. Edits to inline tests count as source edits.

Filters control triggers. Blood still decides what to compile. ReBlood never reads or injects `.env` values. An application that reads the file can see new values after restart. A process that relies on inherited environment variables needs an updated parent environment.

### What happens during a restart?

Only one build or test runs at once. Saves during a job form one pending batch. ReBlood discards outdated builds. After a successful build, it checks the executable and sends SIGINT to the old process group. It allows the leader two seconds to exit, kills remaining group members, and checks that the group is gone before launch.

The application inherits the working directory, environment, stdout, and stderr. Standard input is closed to interactive use. Ctrl-C and SIGTERM cancel pending work. ReBlood leaves Blood's shared cache in place. Processes that deliberately leave their group can outlive the session.

**A restart loses in-memory state and can interrupt requests.** If the new process fails to start, ReBlood waits for another edit. It cannot restore the previous process. Live reload here means automatic rebuild and restart. It does not refresh browsers, patch a running process, or supervise production services.

## Compare tools

| Tool | What happens on save |
| --- | --- |
| ReBlood | Builds a separate Blood executable before stopping the current application. Uses the official CLI for entry selection and tests. |
| [Air](https://github.com/air-verse/air/blob/master/runner/config.go) | Defaults to Go. For Blood, configure the build command, executable, and file extensions. Its build failure policy is configurable. |
| [Watchexec](https://github.com/watchexec/watchexec/blob/main/doc/watchexec.1.md) | Watches arbitrary commands. Restart mode stops the old command first. Preserving a running service across a failed build needs extra coordination. |
| [Blood 0.0.26](https://github.com/anomalyco/blood/tree/v0.0.26/pkg/watch) | The watch library reports changes. Dynamic library reload needs a compatible host. The [CLI watch proposal](https://github.com/anomalyco/blood/issues/2531) describes a separate workflow. |

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| Missing CLI or build tools | Check PATH and the target's toolchain pin. Try `blood build --dev` in the package directory. |
| Missing or ambiguous entry | Enter a workspace member or pass `--entry` at the workspace root. Blood 0.0.26 needs a manifest entry or an explicit name, even for one main function. |
| No restart after a save | Use `--verbose`. Check the watch root, ignore rules, and test filename. Check directory permissions and file descriptor limits if coverage is lost. |
| Build succeeded but HTTP is unavailable | Check the application's exit status and port. ReBlood leaves unrelated processes alone. After resolving a conflict, save again. |
| Group exit could not be confirmed | Inspect the logged group ID and its workers. ReBlood stops the handoff to avoid starting a second copy. |

## Repeat the demo

Run this in the ReBlood source directory after building. The script uses Bash, curl, and a temporary copy of the [HTTP fixture](prototypes/fixture). It checks real responses, process IDs, and port reuse. The port and IDs vary by run.

```sh
bash prototypes/run.sh "$PWD/reblood"
```

[Command verification](docs/readme-checks.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT license](LICENSE)
