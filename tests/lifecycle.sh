#!/bin/bash
source "$(dirname "$0")/harness.sh" "$@"
cp -R prototypes/fixture "$tmp/app"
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
