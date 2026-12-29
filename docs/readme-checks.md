# README command verification

On 2026-12-29, the English and Chinese guides used the same shell commands. The checks ran on macOS 27.2.1 arm64 with Blood 0.0.26 and Apple Clang 21.0.0.

The source build ran in a temporary copy of the package and its locked dependencies. Installation used a temporary HOME and a session-local PATH. The target tests used a separate Blood package named `demo`. The application printed its argument count and values. The HTTP checks used a copy of [the loopback fixture](../prototypes/fixture). No user project, persistent shell profile, or global installation changed.

## Command results

All commands below returned 0. For long-running sessions the checks waited for the expected output, sent SIGINT, and waited for exit. The example invocations are independent. Run the uninstall command last.

| Command | Directory | Observed result |
| --- | --- | --- |
| `blood build -o ./reblood` | ReBlood source | Built reblood.main as a native executable. |
| `./reblood --version` | ReBlood source | Printed `reblood 0.1.0`. |
| `mkdir -p "$HOME/.local/bin"` | ReBlood source | Created the directory under the temporary home. |
| `install -m 755 ./reblood "$HOME/.local/bin/reblood"` | ReBlood source | The installed executable matched the build byte for byte. |
| `export PATH="$HOME/.local/bin:$PATH"` | ReBlood source | The shell resolved reblood to the temporary installation. |
| `reblood --version` | Outside a project | Printed `reblood 0.1.0` without building. |
| `reblood --help` | Outside a project | Printed both usage forms and the option list without building. |
| `reblood` | Target package | Selected demo.main. The program received zero arguments and exited with code 0. The watcher stayed active. |
| `reblood --entry demo.main -- --port 8080` | Target package | Printed `demo 2 --port 8080`. This checks argument forwarding. The HTTP tests use separate free ports. |
| `reblood --delay 300ms --ignore 'generated/**' --ignore 'tmp/**' --verbose --no-color` | Target package | Accepted both patterns. Printed `Trigger: initial build` and `build took 183ms` in plain text. |
| `reblood --test` | Target package | Printed `Tests passed.` for the cached test. No application launched. |
| `blood test` | Target package | One test ran and passed. |
| `blood build --dev` | Target package | Built demo.main as demo. |
| `bash prototypes/run.sh "$PWD/reblood"` | ReBlood source | A 49617, B 49733, retained B 49733, C 49858 on port 49632. The script also checked forced shutdown, cancellation, and port reuse. |
| `unlink "$HOME/.local/bin/reblood"` | Temporary home in the test shell | The installed copy disappeared. The source build remained. |

## Terminal recording

The [animation](assets/demo.gif) and [transcript](assets/demo.txt) come from a separate run of the same executable in a pseudo-terminal. The temporary fixture used a free loopback port as its default. After each save, the recorder matched the HTTP response to the PID in the terminal output. It also checked the response after a failed compilation. The recorder sent Ctrl-C to the terminal and waited for exit.

| Event | HTTP response at 127.0.0.1:50215 |
| --- | --- |
| Initial build | A 50812 |
| Save B | B 50883 |
| Write invalid source | B 50883 |
| Fix and save C | C 50915 |

The animation shortens temporary paths, excerpts the output, and adjusts playback timing for readability. It presents HTTP samples alongside the terminal. The transcript preserves the diagnostic and worker lines. C deliberately catches SIGINT to exercise forced cleanup.

## Additional checks

The source package passed six unit tests, type checking, lint, and a native build. The local, features, lifecycle, and entry scripts passed. They cover repeated saves, invalid options, ignore rules, test failure recovery, process cleanup, and package entry selection. See the [earlier acceptance report](1b.md) for the separate stress run.

Remote installation is [draft material](install-draft.md). No remote installer or tap command was run.
