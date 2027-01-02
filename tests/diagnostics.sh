#!/usr/bin/env bash
source "$(dirname "$0")/harness.sh" "$@"
mkdir "$tmp/project" "$tmp/bin"
cd "$tmp/project"
echo 'Package { name: "demo", entry: "demo.main" }' >package.blood
echo 'namespace demo
pub fn main() {}' >main.blood
"$cli" doctor --no-color >"$log" 2>&1
grep -q 'watcher attached' "$log"
if grep -q $'\033' "$log"; then exit 1; fi
python3 - "$cli" <<'PYTEST'
import os, pty, select, subprocess, sys
for plain in (False, True):
    reader, writer = pty.openpty()
    env = os.environ.copy()
    env.pop("NO_COLOR", None)
    if plain:
        env["NO_COLOR"] = "1"
    subprocess.run([sys.argv[1], "doctor"], env=env, stderr=writer, stdout=writer,
                   check=True, timeout=30)
    data = b""
    while select.select([reader], [], [], .05)[0]:
        data += os.read(reader, 8192)
    os.close(writer)
    os.close(reader)
    assert data and (b"\x1b[" in data) == (not plain)
PYTEST
[[ -z $(find . -name '.reblood.blood-tmp-*') ]]
if BLOOD_CC="$tmp/missing" "$cli" doctor >"$log" 2>&1; then exit 1; fi
grep -q 'BLOOD_CC' "$log"
echo 'Package { name: "demo", toolchain: "0.0.1" }' >package.blood
if (unset BLOOD_TOOLCHAIN; BLOOD_TOOLCHAIN_AUTO=0 "$cli" doctor) >"$log" 2>&1; then exit 1; fi
grep -Fq '[Toolchain conflict]' "$log"
grep -Fq 'BLOOD_TOOLCHAIN=0.0.1' "$log"
if grep -Fq 'blood rewrite' "$log"; then exit 1; fi
BLOOD_TOOLCHAIN=local "$cli" doctor >"$log" 2>&1
grep -q 'watcher attached' "$log"
: >"$log"
unset BLOOD_TOOLCHAIN
start --check
until_ok grep -q 'Toolchain conflict' "$log"
if grep '^\[Toolchain conflict\]' "$log" | grep -Fq 'blood rewrite'; then exit 1; fi
echo 'Package { name: "demo" }' >package.blood
until_ok grep -q 'Passed in' "$log"
: >"$log"
echo 'Package { name: "demo", toolchain: "0.0.1" }' >package.blood
until_ok grep -q 'Toolchain conflict' "$log"
finish
echo 'PASS: pin refusal, explicit override and manifest recovery'
echo 'Package { name: "demo", entry: "demo.main" }' >package.blood
echo 'bad = true' >.reblood.toml
if "$cli" doctor >"$log" 2>&1; then exit 1; fi
echo 'PASS: doctor validates project, configuration, compiler, pin and watcher'

echo '[build]
entry = "missing.entry"
args = ["ignored"]
timeout = "1ms"' >.reblood.toml
: >"$log"
start --check --timeout 0ms
until_ok grep -q 'Passed in' "$log"
echo 'invalid source' >demo_tests.blood
until_ok grep -q 'Failed after' "$log"
echo 'namespace demo' >demo_tests.blood
recovered() { [[ $(grep -c 'Passed in' "$log") -ge 2 ]]; }
until_ok recovered
finish
if grep -Eq '^(started|build|test) [0-9]|Timeout' "$log"; then exit 1; fi
echo 'PASS: check mode recovers on test edits and ignores app settings'

# A controlled build stalls only after a previous application is running.
cat >"$tmp/bin/blood" <<'TOOL'
#!/bin/bash
set -eu
if [[ ${!#} == --help ]]; then exit 0; fi
if [[ -f stall ]]; then
    echo "$$" >blocked
    exec sleep 60
fi
if [[ -f loop ]]; then
    echo 'namespace demo' >generated.blood
    exit 0
fi
if [[ ${!#} == check ]]; then exit 0; fi
printf '#!/bin/sh\nexec sleep 60\n' >"${!#}"
chmod +x "${!#}"
TOOL
chmod +x "$tmp/bin/blood"
export PATH="$tmp/bin:$PATH"
echo '[build]
timeout = "500ms"' >.reblood.toml
: >"$log"
start
until_ok grep -q '^started ' "$log"
old=$(awk '/^started /{print $2;exit}' "$log")
touch stall
echo '// edit' >>main.blood
until_ok grep -q 'Timeout' "$log"
until_ok grep -q 'Previous application is still running' "$log"
gone "$(cat blocked)"
kill -0 "$old"
unlink stall
echo '// fixed' >>main.blood
restarted() { [[ $(grep -c '^started ' "$log") -ge 2 ]]; }
until_ok restarted
gone "$old"
finish
echo 'PASS: timeout stops only the job, preserves the app and accepts a later fix'

: >"$log"
touch loop
start --check --delay 10ms
until_ok grep -q 'Possible reload loop' "$log"
count=$(grep -c '^check ' "$log")
sleep .3
[[ $(grep -c '^check ' "$log") == "$count" ]]
unlink loop
echo '// edit while cooling down' >>main.blood
sleep .25
[[ $(grep -c '^check ' "$log") == "$count" ]]
resumed() { [[ $(grep -c '^check ' "$log") -gt $count ]]; }
until_ok resumed
finish
echo 'PASS: generated edits trigger feedback loop protection'
