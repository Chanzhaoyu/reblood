#!/bin/bash
source "$(dirname "$0")/harness.sh" "$@"
mkdir "$tmp/普通 项目"
cd "$tmp/普通 项目"
echo 'Package { name: "demo", entry: "demo.main" }' >package.blood
write_app() {
    printf 'namespace demo\npub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {\n    std.sys.Stdio.write_out("%s\\n")?\n}\n' "$1" >main.blood
}
echo 'invalid source' >main.blood
start
until_ok grep -q '^build failed' "$log"
write_app first
until_ok grep -q '^first$' "$log"
until_ok grep -q '^Application exited: code 0' "$log"
baseline=$(wc -l <"$log")
for i in {1..20}; do write_app "save-$i"; done
until_ok grep -q '^save-20$' "$log"
twice() { [[ $(grep -c "^Application exited: code 0" "$log") == 2 ]]; }
until_ok twice
finish
# A late filesystem batch may invalidate the first build. Only the final
# save may launch, and any extra build must have been explicitly discarded.
tail -n "+$((baseline+1))" "$log" >"$tmp/burst"
discarded=$(grep -c '^Discarding outdated build' "$tmp/burst" || true)
[[ $(grep -c '^build [0-9]' "$tmp/burst") == $((discarded+1)) ]]
[[ $(grep -c '^started [0-9]' "$tmp/burst") == 1 ]]
[[ $(grep '^save-' "$tmp/burst") == save-20 ]]
echo "PASS: default entry, initial failure recovery, one-shot program, 20 saves"
echo 'Package { name: "demo" }' >package.blood
cat >main.blood <<'BLOOD'
namespace demo
pub fn main() -> u8 needs { std.sys.Stdio, std.sys.Env } fails { std.sys.IoError } {
    let a = std.os.args()
    std.sys.Stdio.write_out("args [${a[0]}][${a[1]}][${a[2]}]\n")?
    7
}
BLOOD
start --entry demo.main -- '' 'hello world' '--flag=$HOME; "quote" $(touch injected)'
until_ok grep -q '^Application exited: code 7' "$log"
grep -Fx 'args [][hello world][--flag=$HOME; "quote" $(touch injected)]' "$log"
[[ ! -e injected ]]
finish
echo "PASS: explicit entry, literal arguments, nonzero exit"
