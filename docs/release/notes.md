# ReBlood v0.1.0

> Draft release notes. This version has been built and rehearsed locally but is not published.

ReBlood is an unofficial live reload tool for native Blood programs. Save a file to rebuild. If compilation fails, the previous process keeps running while you fix the error.

## Try it

Open the directory containing your application's `package.blood` and run `reblood`. Save a source file and check the new process ID. Press Ctrl-C to stop the session. Use `reblood --test` to rerun tests without starting the application.

- Override the entry with `--entry`. Pass application arguments after `--`.
- Set the delay with `--delay`, exclude paths with `--ignore`, and inspect triggers with `--verbose`.
- Keep using your project's official Blood toolchain. No application changes or ReBlood configuration file are required.

## Downloads

| File | Purpose |
| --- | --- |
| `reblood-0.1.0-macos-arm64.tar.gz` | One native Apple silicon executable and the MIT license |
| `reblood-0.1.0-linux-arm64.tar.gz` | One native Linux arm64 (aarch64) executable and the MIT license |
| `reblood-0.1.0-linux-x86_64.tar.gz` | One native Linux x86_64 executable and the MIT license |
| `SHA256SUMS.txt` | SHA-256 digests for the three archives and installer |
| `install.sh` | Optional installer. It selects only the archive matching the current OS and CPU. |

Each archive contains just `reblood` and `LICENSE`. A Linux download contains no macOS program, other Linux architecture, Blood runtime, toolchain, or temporary build output. There is no universal archive. Verify the unique matching archive entry against its trusted digest before extracting it. Review the installer and verify its digest before running it. Building a project requires the official Blood CLI on PATH and your project's native build tools.

## Compatibility and limits

Tested on macOS 27.2.1 arm64 with Blood 0.0.26 and Apple Clang 21. Linux packages were built and tested in Ubuntu 24.04 containers with Blood 0.0.26 and Clang 18.1.3. The Linux x86_64 container used Rosetta translation on Apple silicon, which is not equivalent to performance testing on physical x86_64 hardware. Linux executables depend on the system libc and have only been verified on Ubuntu 24.04. Each platform completed 100 consecutive HTTP restarts and final archive installation rehearsals. The macOS executable uses an ad hoc signature and has not been notarized.

Restarts discard in-memory state and can interrupt requests. A successful build does not guarantee that the application will start or become ready. There is no rollback if startup fails. Interactive stdin and cleanup of workers that detach from the managed process group are outside this version's scope.
