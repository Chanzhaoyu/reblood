# Contributing to ReBlood

ReBlood is an independent development tool for native Blood programs. Changes should keep the default workflow usable in an existing package without edits to application code or a custom compiler.

## Report a problem

Include the OS and architecture, Blood and Clang versions, ReBlood version, and a minimal package that reproduces the problem. Give the exact arguments, the file operations in order, and the expected and observed results.

For reload problems, include the relevant `--verbose` output and the old and new process IDs. For HTTP services, include the response before and after the change. Remove private paths, tokens, and environment values. Never attach a real `.env` file.

## Build locally

Use the official Blood toolchain pinned in [package.blood](package.blood) and Clang 16 or newer. Keep [package.lock](package.lock) with the manifest. The build uses the official watch and walk packages. A first build may need network access.

Run commands from the ReBlood source root. Keep application changes in temporary projects.

```sh
blood build -o ./reblood
./reblood --version
```

## Find the code

| File | Responsibility |
| --- | --- |
| [options.blood](options.blood) | Parse arguments, validate durations, and construct official CLI arguments. |
| [filter.blood](filter.blood) | Decide which paths count, read ignore rules, and track files in moved directories. |
| [schedule.blood](schedule.blood) | Collect events, handle overflow, and maintain the delay deadline. |
| [main.blood](main.blood) | Manage the session, serialize jobs, and coordinate handoffs. |
| [process.blood](process.blood) | Launch children, wait for exit, and check process groups. |
| [main_tests.blood](main_tests.blood) | Test parsing, filters, and timing with explicit clock values. |

Keep CLI messages and source comments in English. Use argument arrays for subprocesses. Keep the target's working directory, environment, and official toolchain selection intact. Signal only processes owned by the current session.

## Verify a change

Run the tests that cover the behavior you changed. Use `blood check` and `blood test` after Blood edits. For a complete local verification, run the following commands. Rebuild before running shell tests so they exercise the edited binary.

```sh
blood check
blood test
blood lint
blood build -o ./reblood
bash tests/local.sh
bash tests/features.sh
bash tests/lifecycle.sh
bash tests/release.sh
bash prototypes/entries.sh
bash prototypes/run.sh "$PWD/reblood"
blood check
```

The scripts use Bash, curl, and standard Unix process tools. They create temporary projects and use loopback ports. Pass the absolute path to the binary. Without that argument the HTTP script runs the stage 0 prototype.

On Linux, `bash prototypes/faults.sh "$PWD/reblood"` injects a real kernel inotify queue overflow and a fatal watcher read error. The first must rebuild the latest source on the same HTTP port. The second uses a test-only `LD_PRELOAD` helper built from [prototypes/fault_read.c](prototypes/fault_read.c), must exit nonzero with a diagnostic, and must stop the application. The helper is not linked into ReBlood or included in release archives. macOS FSEvents injection is not covered by this script.

For changes to process handling, file watching, or resource cleanup, also run the longer check. It uses `lsof` to count file descriptors.

```sh
bash prototypes/run.sh "$PWD/reblood" --stress
```

For packaging or installer changes, also run `bash tests/install.sh`. It builds a fresh native archive, starts an ephemeral loopback download server, exercises failures that must retain the old executable, and runs the installed binary against the HTTP fixture. `bash tests/release.sh` checks that missing platforms, installer drift, and archives carrying extra runtime files are rejected.

Test changes to timing with explicit events or a controllable clock. Use a readiness probe, a deadline, and failure cleanup in end-to-end tests. Verify that a broken build leaves the old PID serving requests. Check the worker group after shutdown. Do not kill an existing service to make a test pass.

## Prepare a contribution

- Explain the problem and include a regression test for behavior changes.
- List the commands you ran and the platform you tested. Mark unavailable platforms as unverified.
- Update both READMEs together when changing the CLI. Refresh the [command record](docs/readme-checks.md) and the [unreleased changes](CHANGELOG.md).
- Keep the change focused. Leave generated executables, caches, credentials, and local paths out of the submission.

The project uses the [MIT license](LICENSE). See that file for the copyright notice.
