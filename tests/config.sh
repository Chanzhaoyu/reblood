#!/bin/bash
source "$(dirname "$0")/harness.sh" "$@"
mkdir "$tmp/web"
cd "$tmp/web"
"$cli" init
grep -Fx 'delay = "50ms"' .reblood.toml
echo '# keep' >>.reblood.toml
if "$cli" init; then exit 1; fi
grep -q '# keep' .reblood.toml
"$cli" init -c web.toml
echo 'Package { name: "demo", entry: "demo.main" }' >package.blood
echo 'namespace demo
pub fn main() needs { std.sys.Env, std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out("got ${std.os.args()[0]}\n")?
}' >main.blood
mkdir -p tmp frontend/node_modules frontend/vendor
touch tmp/keep
for group in build watch log; do grep -Fx "[$group]" .reblood.toml; done
sed 's/^args = .*/args = ["from config"]/; s/^verbose = false/verbose = true/' .reblood.toml >edited
mv edited .reblood.toml
start --include-ext html
until_ok grep -q '^got from config' "$log"
grep -F '/tmp/.reblood.blood-tmp-' "$log"
touch frontend/node_modules/a.html tmp/ignore.html
sleep .5
[[ $(grep -c '^build [0-9]' "$log") == 1 ]]
touch index.html
until_ok grep -q '^Change: index.html' "$log"
finish
[[ -f tmp/keep ]]
cat >web.toml <<'TOML'
tmp_dir = "cache/build"
delay = "60s"
entry = "wrong.main"
args = ["wrong"]
exclude_dir = ["vendor"]
include_ext = ["css"]
ignore = ["generated/**"]
verbose = true
TOML
: >"$log"
start -c web.toml --entry demo.main --delay 30ms -- 'cli arg'
until_ok grep -q '^got cli arg' "$log"
grep -F '/cache/build/.reblood.blood-tmp-' "$log"
mkdir generated
touch generated/x.css frontend/vendor/a.css
sleep .5
[[ $(grep -c '^build [0-9]' "$log") == 1 ]]
touch frontend/app.css
twice() { [[ $(grep -c '^got cli arg' "$log") == 2 ]]; }
until_ok twice
finish
ln -s "$tmp" escape
for bad in 'watch.entry = "wrong"' 'bad.key = true' $'delay = "2s"\nwatch.delay = "1s"' 'tmp_dir = "../bad"' 'tmp_dir = "escape/new"' 'delay = 2' 'unknown = true' 'args = [1]' 'bad = ['; do
    echo "$bad" >web.toml
    rc=0
    "$cli" -c web.toml >>"$log" 2>&1 || rc=$?
    [[ $rc == 2 ]]
done
[[ ! -e $tmp/new ]]
echo 'PASS: config, defaults, overrides, filters and local session cleanup'
