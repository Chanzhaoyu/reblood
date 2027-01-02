#!/bin/bash
source "$(dirname "$0")/harness.sh" "$@"
cp -R tests/fixture "$tmp/app"
cd "$tmp/app"
port=$((30000+RANDOM%25000))
empty_group() { ! kill -0 -- "-$1" 2>/dev/null; }
http() { curl --noproxy '*' -fsS --max-time 1 "http://127.0.0.1:$port/" 2>/dev/null; }
ready() {
    pid=$(awk '/^started /{print $2}' "$log" | tail -1)
    [[ -n $pid && $(http) == "$1 $pid" ]]
}
edit() { printf 'namespace demo\npub fn version() -> str { "%s" }\n' "$1" >version.blood; }
# A second instance must not displace the previous owner of the port.
start --verbose -- "$port"
until_ok ready A
owner=$monitor
first=$pid
monitor=
sibling=$owner
start -- "$port"
until_ok grep -q '^Application exited:' "$log"
[[ $(http) == "A $first" ]]
kill -TERM "$monitor"
until_ok gone "$monitor"
wait "$monitor"
monitor=$owner
sibling=
[[ $(http) == "A $first" ]]
echo 'PASS: independent sessions and port conflict'
# The worker stays in the managed group when the leader dies.
[[ $(ps -p "$first" -o ppid= | tr -d ' ') == "$monitor" ]]
kill -KILL "$first"
until_ok empty_group "$first"
until_ok grep -q '^Application exited: signal 9' "$log"
edit C
until_ok ready C
old=$pid
edit D
switching() { [[ $(grep -c '^built ' "$log") -ge 4 ]]; }
until_ok switching
edit E
until_ok ready E
until_ok empty_group "$old"
[[ $(grep -c '^started ' "$log") == 4 ]]
echo 'PASS: crash recovery, worker cleanup and save during handoff'
edit C
until_ok ready C
old=$pid
before=$(grep -c '^started ' "$log")
built=$(grep -c '^built ' "$log")
edit F
built_again() { [[ $(grep -c '^built ' "$log") -gt $built ]]; }
until_ok built_again
finish
until_ok empty_group "$old"
[[ $(grep -c '^started ' "$log") == "$before" ]]
echo 'PASS: exit during handoff'
: >"$log"
cat >slow_tests.blood <<'BLOOD'
namespace demo
test "hold" {
    provide { std.sys.Host } {
        std.sys.write_text("barrier", "${std.sys.Process.pid()}")?
        std.sys.Clock.sleep(std.time.millis(60000))
    }
}
BLOOD
start --test
until_ok test -s barrier
runner=$(cat barrier)
kill -0 "$runner"
job=$(awk '/^test [0-9]+$/{print $2}' "$log"|tail -1)
[[ $(ps -o pgid= -p "$job" | tr -d ' ') == "$job" ]]
finish
until_ok empty_group "$job"
until_ok gone "$runner"
grep -q '^cancel test' "$log"
echo 'PASS: exit during real test'

# Exercise both an exec failure and a process that starts but fails immediately.
: >"$log"
export REBLOOD_REAL_BLOOD=$(command -v blood)
mkdir "$tmp/bin"
cat >"$tmp/bin/blood" <<'SH'
#!/bin/bash
set -eu
if [[ ${!#} == --help ]]; then exit 0; fi
"$REBLOOD_REAL_BLOOD" "$@"
out=${!#}
[[ $out == *"/.reblood.blood-tmp-"*"/app-"* ]]
case $(cat mode) in
    missing) printf '#!/missing/interpreter\n' >"$out" ;;
    fail) printf '#!/bin/sh\nexit 7\n' >"$out" ;;
    success) printf '#!/bin/sh\nexit 0\n' >"$out" ;;
esac
SH
chmod +x "$tmp/bin/blood"
export PATH="$tmp/bin:$PATH"
echo normal >mode
edit A
start --verbose -- "$port"
until_ok ready A
first=$pid
output=$(sed -n 's/^built //p' "$log" | tail -1)
[[ $output == */app-current ]]
# A failed snapshot must leave the running version and prior files intact.
builds=$(grep -c "^build [0-9]" "$log")
collision=${output%/*}/app-backup-$((builds + 1))
echo keep >"$collision"
edit blocked
until_ok grep -q '^Cannot save the previous executable' "$log"
[[ $(cat "$collision") == keep && $(http) == "A $first" ]]
rm "$collision"
# A compiler error must not consume the snapshot needed by the next failed launch.
echo 'invalid source' >version.blood
until_ok grep -q '^build failed' "$log"
[[ $(http) == "A $first" ]]
restored() { ready A && [[ $pid != "$old" ]]; }
for mode in missing fail; do
    old=$pid
    echo "$mode" >mode
    edit "$mode"
    until_ok empty_group "$old"
    until_ok restored
done
[[ $(grep -c '^Restarting previous build ' "$log") == 2 ]]
echo normal >mode
edit B
until_ok ready B
single_binary() { [[ $(find tmp -name 'app-*' -type f | wc -l | tr -d ' ') == 1 ]]; }
until_ok single_binary
[[ $(grep '^built ' "$log" | sort -u | wc -l) -eq 1 ]]
grep -Eq '^Trigger delay [0-9]+ms, snapshot [0-9]+ms' "$log"
grep -Eq '^Switch [0-9]+ms, trigger to launch [0-9]+ms' "$log"
echo success >mode
edit once
until_ok grep -q '^Application exited: code 0' "$log"
finish
[[ $(grep -c '^Restarting previous build ' "$log") == 2 ]]
echo 'PASS: failed launches restore HTTP with original arguments and normal exits do not roll back'
