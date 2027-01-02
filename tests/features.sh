#!/bin/bash
source "$(dirname "$0")/harness.sh" "$@"
version=$(awk -F'"' '/^[[:space:]]*version:/ {print $2}' package.blood)
cd "$tmp"
"$cli" --help | grep -q -- '--ignore'
[[ $("$cli" --version) == "reblood $version" ]]
reject() {
    local rc=0
    "$cli" "$@" >out 2>&1 || rc=$?
    [[ $rc == 2 ]]
}
reject --test --entry app.main
reject --delay 2
reject --test -- x
reject --unknown
reject
mkdir app bin
cd app
manifest() { echo "Package { name: \"app\", entry: \"$1\" }" >package.blood; }
manifest app.main
cat >main.blood <<'BLOOD'
namespace app
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out("default entry\n")?
}
BLOOD
cat >other.blood <<'BLOOD'
namespace app.other
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out("other entry\n")?
}
BLOOD
mkdir sub generated
printf '.env\npackage.blood\nsub/*.blood\n' >.gitignore
echo '!keep.blood' >sub/.gitignore
echo 'Lock { deps: [] }' >package.lock
start --verbose --no-color --ignore 'generated/**' --ignore 'skip.blood' --delay 80ms
runs() { grep -c '^Application exited: code 0' "$log" || true; }
reached() { [[ $(runs) == "$1" ]]; }
until_ok reached 1
echo 'namespace app' >skip.blood
echo 'namespace app' >generated/a.blood
echo 'namespace app' >sub/ignored.blood
echo 'namespace app' >abc_tests.blood
echo 'Lock { deps: [] }' >package.lock
echo 'HIDDEN_ENV_SENTINEL' >.env
until_ok reached 2
grep -q '^Change: .env$' "$log"
if grep -Eq '^Change: (skip|generated|sub/ignored|abc_tests|package.lock)|HIDDEN_ENV_SENTINEL' "$log"; then exit 1; fi
echo 'namespace app' >sub/keep.blood
echo 'namespace app' >>abc_tests.blood
until_ok reached 3
mv sub/keep.blood moved.blood
until_ok reached 4
rm moved.blood
until_ok reached 5
echo 'broken' >package.blood
until_ok grep -q '^build failed' "$log"
manifest app.other.main
until_ok reached 6
grep -q '^other entry' "$log"
echo '!ignored.blood' >sub/.gitignore
echo 'namespace app' >sub/ignored.blood
until_ok reached 7
mkdir "$tmp/incoming"
echo "namespace app" >"$tmp/incoming/added.blood"
mv "$tmp/incoming" incoming
until_ok reached 8
mv incoming "$tmp/outgoing"
until_ok reached 9
finish
echo 'PASS: filtering, lock rewrite, .env, rename, delete, manifest recovery and entry'
: >"$log"
write_test() {
    printf 'namespace app\ntest "changes" { assert %s }\n' "$1" >abc_tests.blood
}
write_test false
start --test --verbose --delay 0ms
until_ok grep -q '^Tests failed' "$log"
write_test true
until_ok grep -q '^Tests passed' "$log"
if grep -Eq '^(started |default entry|other entry)' "$log"; then exit 1; fi
finish
echo 'PASS: test failure and recovery without application'
# Hold a completed real build before the CLI reports its exit status.
export REBLOOD_REAL_BLOOD=$(command -v blood)
export REBLOOD_BARRIER=$tmp
cat >"$tmp/bin/blood" <<'SH'
#!/bin/bash
set -eu
if [[ ${!#} == --help ]]; then exit 0; fi
if [[ -e "$REBLOOD_BARRIER/block" ]]; then
    mv "$REBLOOD_BARRIER/block" "$REBLOOD_BARRIER/consumed"
    "$REBLOOD_REAL_BLOOD" "$@"
    echo "$$" >"$REBLOOD_BARRIER/paused"
    kill -STOP "$$"
    exit 0
fi
exec "$REBLOOD_REAL_BLOOD" "$@"
SH
chmod +x "$tmp/bin/blood"
export PATH="$tmp/bin:$PATH"
: >"$log"
touch "$tmp/block"
start --verbose
until_ok test -s "$tmp/paused"
job=$(cat "$tmp/paused")
[[ $(ps -o ppid= -p "$job"|tr -d ' ') == "$monitor" ]]
for i in {1..20}; do echo "namespace app" >"edit$i.blood"; done
until_ok grep -q '^Change: edit20.blood' "$log"
[[ $(grep -c '^build [0-9]' "$log") == 1 ]]
kill -CONT "$job"
until_ok reached 1
finish
grep -q '^Discarding outdated build' "$log"
[[ $(grep -c '^build [0-9]' "$log") == 2 && $(grep -c '^started ' "$log") == 1 ]]
echo 'PASS: busy changes coalesced, stale output discarded'
# Replace a successful build with an unrunnable script. Linux reports an immediate exit; some systems reject the launch.
: >"$log"
cat >"$tmp/bin/blood" <<'SH'
#!/bin/bash
set -eu
if [[ ${!#} == --help ]]; then exit 0; fi
"$REBLOOD_REAL_BLOOD" "$@"
if [[ -f "$REBLOOD_BARRIER/corrupt" ]]; then
    out=${!#}
    [[ $out == *"/.reblood.blood-tmp-"*"/app-"* ]]
    printf '#!/missing/reblood-test-interpreter\n' >"$out"
    mv "$REBLOOD_BARRIER/corrupt" "$REBLOOD_BARRIER/done"
fi
SH
touch "$tmp/corrupt"
start --verbose
until_ok grep -Eq '^(Cannot start |Application exited: code 127)' "$log"
manifest app.main
until_ok reached 1
finish
echo 'PASS: launch failure or immediate exit 127 and recovery'
