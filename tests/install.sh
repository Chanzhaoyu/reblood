#!/usr/bin/env bash
# Exercise the packaged installer against an ephemeral loopback server.
set -euo pipefail
source "$(dirname "$0")/../scripts/sha256.sh"
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
server=
cleanup() {
    if [[ -n $server ]]; then
        kill "$server" 2>/dev/null || true
        wait "$server" 2>/dev/null || true
    fi
    rm -rf "$tmp"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
version=$(awk -F'"' '/^[[:space:]]*version:/ {print $2}' package.blood)
case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) host=macos-arm64 ;;
    Linux-x86_64) host=linux-x86_64 ;;
    Linux-aarch64|Linux-arm64) host=linux-arm64 ;;
    *) echo "Unsupported test host" >&2; exit 1 ;;
esac
archive=reblood-$version-$host.tar.gz
root=$PWD
mkdir "$tmp/project"
(cd "$tmp/project" && sh "$root/install.sh" --source --project)
[[ $("$tmp/project/bin/reblood" --version) == "reblood $version" ]]
[[ ! -e $tmp/project/package.blood ]]
assets=${1:-"$tmp/assets"}
if [[ $# == 0 ]]; then bash scripts/package.sh "v$version" "$assets"; fi
(cd "$assets" && sha256 -c SHA256SUMS.txt)
sh scripts/release-installer.sh "$version" | cmp - "$assets/install.sh"
site="$tmp/www/v$version"
mkdir -p "$site" "$tmp/bin" "$tmp/old"
cp "$assets/$archive" "$assets/SHA256SUMS.txt" "$site/"
pin=$(awk -v a="$archive" '$2 == a {print $1}' "$site/SHA256SUMS.txt")
[[ ${#pin} == 64 ]]
entries=$(tar -tzf "$site/$archive" | LC_ALL=C sort | tr '\n' ' ')
[[ $entries == 'LICENSE reblood ' ]]
tar -xOzf "$site/$archive" LICENSE | cmp - LICENSE
# Compile an isolated, distinct prior version. It is never a published tag.
cp ./*.blood package.lock "$tmp/old/"
for file in main.blood package.blood; do
    sed "s/${version//./[.]}/0.0.0/g" "$file" >"$tmp/old/$file"
done
(cd "$tmp/old" && blood --frozen build --release -o ./reblood)
[[ $("$tmp/old/reblood" --version) == 'reblood 0.0.0' ]]
python3 -u - "$tmp/www" >"$tmp/port" 2>"$tmp/http.log" <<'PY' &
from http.server import HTTPServer, SimpleHTTPRequestHandler
from functools import partial
from pathlib import Path
import sys

class Handler(SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path.endswith(".tar.gz") and Path(self.directory, "truncate").exists():
            self.send_response(200)
            self.send_header("Content-Length", "4096")
            self.end_headers()
            self.wfile.write(b"partial")
            return
        super().do_GET()

with HTTPServer(("127.0.0.1", 0), partial(Handler, directory=sys.argv[1])) as server:
    print(server.server_port, flush=True)
    server.serve_forever()
PY
server=$!
for _ in {1..100}; do
    if [[ -s $tmp/port ]]; then break; fi
    sleep 0.05
done
port=$(cat "$tmp/port")
[[ $port =~ ^[0-9]+$ ]]
# Redirect only the documented GitHub release URLs to the loopback fixture.
export REAL_CURL=$(command -v curl) FIXTURE_PORT="$port" FIXTURE_VERSION="$version"
mkdir "$tmp/download"
cat >"$tmp/download/curl" <<'SH'
#!/bin/bash
set -eu
url=
output=(-o -)
while (( $# )); do
    case "$1" in
        -o) output=(-o "$2"); shift ;;
        https://github.com/Chanzhaoyu/reblood/releases/latest/download/SHA256SUMS.txt)
            url=/v$FIXTURE_VERSION/SHA256SUMS.txt ;;
        https://github.com/Chanzhaoyu/reblood/releases/download/v"$FIXTURE_VERSION"/*)
            url=/v$FIXTURE_VERSION/${1##*/} ;;
    esac
    shift
done
[[ -n $url ]] || exit 2
if [[ $url == *.tar.gz && -n ${CHECK_ONLY:-} ]]; then exit 1; fi
if [[ $url == *.tar.gz && -n ${REPLACE_TARGET:-} ]]; then
    target="$(dirname "$0")/../安装 目录/reblood"
    mv "$target" "$target.old"
    echo replacement >"$target"
fi
exec "$REAL_CURL" -q --noproxy '*' --max-time 15 -fsS "http://127.0.0.1:$FIXTURE_PORT$url" "${output[@]}"
SH
chmod +x "$tmp/download/curl"
export PATH="$tmp/download:$PATH"
dest="$tmp/安装 目录"
tool="$dest/reblood"
installer=(sh "$assets/install.sh" --dir "$dest" --version "$version")
reject() {
    local reason=$1
    shift
    if "$@" >"$tmp/log" 2>&1; then echo "Unexpected success: $reason" >&2; exit 1; fi
    grep -F "$reason" "$tmp/log" || { cat "$tmp/log"; exit 1; }
    cmp "$tool" "$tmp/old/reblood"
    [[ -x $tool && -z $(find "$dest" -name '.reblood-install.*') ]]
}
(cd "$tmp/project" && sh -s -- --project <"$assets/install.sh")
tar -xOzf "$site/$archive" reblood | cmp - "$tmp/project/bin/reblood"
HOME="$tmp/home" sh -s -- <"$assets/install.sh"
[[ $("$tmp/home/.local/bin/reblood" --version) == "reblood $version" ]]
installed="$tmp/home/.local/bin/reblood"
"$installed" uninstall </dev/null
printf 'n\n' | "$installed" uninstall
[[ -x $installed ]]
printf 'y\n' | "$installed" uninstall
[[ ! -e $tmp/home/.local/bin/reblood ]]
(
    cd "$tmp/project"
    echo 'invalid config' >.reblood.toml
    touch bin/keep
    ./bin/reblood uninstall --yes
    [[ ! -e bin/reblood && -e bin/keep ]]
    grep -Fx 'invalid config' .reblood.toml
)
echo 'PASS: fresh install, cancellation, confirmation and project cleanup'
mkdir -p "$dest"
cp "$tmp/old/reblood" "$tool"
CHECK_ONLY=1 "$tool" update --check >"$tmp/check"
grep -Fx "Current version: 0.0.0" "$tmp/check"
grep -Fx "Latest version: $version" "$tmp/check"
cmp "$tool" "$tmp/old/reblood"
# A package manager owns these files. Updates must go through it.
export TEST_TAP="$(cd "$tmp" && pwd -P)/chanzhaoyu/homebrew-tap"
git init -q -b main "$tmp/upstream"
git -C "$tmp/upstream" -c user.name=test -c user.email=test@example.org -c commit.gpgsign=false commit -qm initial --allow-empty
git clone -q "$tmp/upstream" "$TEST_TAP"
git -C "$tmp/upstream" -c user.name=test -c user.email=test@example.org -c commit.gpgsign=false commit -qm release --allow-empty
cat >"$tmp/download/brew" <<'SH'
#!/bin/sh
if [ "$1" = --prefix ]; then echo "$TEST_PREFIX"; exit 0; fi
case "$1" in
    --repository) [ "$2" = chanzhaoyu/tap ] || exit 1; echo "$TEST_TAP"; exit 0 ;;
    update) exit 1 ;;
    upgrade) [ "$HOMEBREW_NO_AUTO_UPDATE" = 1 ] || exit 1 ;;
    list) echo "reblood 0.0.0 ${INSTALLED_VERSION:-$FIXTURE_VERSION}"; exit 0 ;;
    uninstall) ;;
    *) exit 1 ;;
esac
printf '%s\n' "$*" >"$BREW_LOG"
exit "${BREW_STATUS:-0}"
SH
chmod +x "$tmp/download/brew"
for kind in Cellar Caskroom; do
    managed="$tmp/$kind/reblood/0.0.0"
    mkdir -p "$managed"
    cp "$tmp/old/reblood" "$managed/reblood"
    : >"$tmp/brew.log"
    if TEST_PREFIX="$tmp/other" BREW_LOG="$tmp/brew.log" "$managed/reblood" update; then exit 1; fi
    [[ ! -s $tmp/brew.log ]]
    "$managed/reblood" update --check | grep -Fx "Latest version: $version"
    touch "$TEST_TAP/local"
    if TEST_PREFIX="$tmp" BREW_LOG="$tmp/brew.log" "$managed/reblood" update; then exit 1; fi
    [[ ! -s $tmp/brew.log && -f $TEST_TAP/local ]]
    unlink "$TEST_TAP/local"
    TEST_PREFIX="$tmp" BREW_LOG="$tmp/brew.log" "$managed/reblood" update
    [[ $(git -C "$TEST_TAP" rev-parse HEAD) == $(git -C "$tmp/upstream" rev-parse HEAD) ]]
    if INSTALLED_VERSION=0.0.0 TEST_PREFIX="$tmp" BREW_LOG="$tmp/brew.log" "$managed/reblood" update; then exit 1; fi
    if BREW_STATUS=1 TEST_PREFIX="$tmp" BREW_LOG="$tmp/brew.log" "$managed/reblood" update; then exit 1; fi
    flag=--formula
    if [[ $kind == Caskroom ]]; then flag=--cask; fi
    grep -Fx "upgrade $flag chanzhaoyu/tap/reblood" "$tmp/brew.log"
    if TEST_PREFIX="$tmp/other" BREW_LOG="$tmp/brew.log" "$managed/reblood" uninstall -y; then exit 1; fi
    grep -Fx "upgrade $flag chanzhaoyu/tap/reblood" "$tmp/brew.log"
    TEST_PREFIX="$tmp" BREW_LOG="$tmp/brew.log" "$managed/reblood" uninstall -y
    grep -Fx "uninstall $flag reblood" "$tmp/brew.log"
    if BREW_STATUS=1 TEST_PREFIX="$tmp" BREW_LOG="$tmp/brew.log" "$managed/reblood" uninstall -y; then exit 1; fi
    cmp "$managed/reblood" "$tmp/old/reblood"
done
git -C "$TEST_TAP" -c user.name=test -c user.email=test@example.org -c commit.gpgsign=false commit -qm local --allow-empty
: >"$tmp/brew.log"
if TEST_PREFIX="$tmp" BREW_LOG="$tmp/brew.log" "$managed/reblood" update; then exit 1; fi
[[ ! -s $tmp/brew.log ]]
echo 'PASS: read-only checks, targeted tap refresh, local changes and upgrade verification'
if REPLACE_TARGET=1 "$tool" update >"$tmp/log" 2>&1; then exit 1; fi
grep -F 'Binary changed on disk' "$tmp/log"
grep -Fx replacement "$tool"
mv "$tool.old" "$tool"
# Run the update from outside its installation directory, through a symlink.
ln -s "$tool" "$tmp/link"
"$tmp/link" update
[[ -L "$tmp/link" && $("$tmp/link" --version) == "reblood $version" ]]
"$tool" update
"$tool" update --check | grep -Fx 'Already up to date.'
cp "$tmp/old/reblood" "$tool"
touch "$tmp/www/truncate"
reject 'curl: (18)' "${installer[@]}"
unlink "$tmp/www/truncate"
reject 'Pinned SHA-256 mismatch' "${installer[@]}" --sha256 "$(printf '%064d' 0)"
printf 'corruption' >>"$site/$archive"
reject 'SHA-256 verification failed' "$tool" update
reject 'Archive SHA-256 mismatch' "${installer[@]}"
cp "$assets/$archive" "$site/$archive"
cat "$assets/SHA256SUMS.txt" >>"$site/SHA256SUMS.txt"
reject 'duplicate SHA-256 entry' "${installer[@]}"
echo "bad  $archive" >"$site/SHA256SUMS.txt"
reject 'invalid or duplicate' "${installer[@]}"
: >"$site/SHA256SUMS.txt"
reject 'Missing, invalid' "${installer[@]}"
cp "$assets/SHA256SUMS.txt" "$site/SHA256SUMS.txt"
mv "$site/$archive" "$tmp/good.tar.gz"
reject '404' "${installer[@]}"
(cd "$tmp/old" && COPYFILE_DISABLE=1 tar -czf "$site/$archive" reblood)
(cd "$site" && sha256 "$archive" >SHA256SUMS.txt)
reject 'Binary version verification failed' "$tool" update
reject 'Unexpected binary version' "${installer[@]}"
mv "$tmp/good.tar.gz" "$site/$archive"
cp "$assets/SHA256SUMS.txt" "$site/SHA256SUMS.txt"
cat >"$tmp/bin/uname" <<'SH'
#!/bin/sh
case "$1" in
    -s) printf '%s\n' "${FAKE_OS:-Darwin}" ;;
    -m) printf '%s\n' "${FAKE_ARCH:-riscv64}" ;;
esac
SH
chmod +x "$tmp/bin/uname"
reject 'Unsupported platform: Darwin riscv64' env PATH="$tmp/bin:$PATH" "${installer[@]}"
reject 'Unsupported platform: Linux riscv64' env PATH="$tmp/bin:$PATH" FAKE_OS=Linux "${installer[@]}"
echo 'PASS: all failures kept the old executable'
"${installer[@]}" --sha256 "$pin"
[[ $("$tool" --version) == "reblood $version" ]]
tar -xOzf "$site/$archive" reblood | cmp - "$tool"
[[ -z $(find "$dest" -name '.reblood-install.*') ]]
echo 'PASS: verified upgrade and byte-for-byte match'
PATH=${PATH#*:} bash tests/http.sh "$tool"
python3 - "$tool" <<'PYTEST'
from pathlib import Path
import subprocess, sys
tool = Path(sys.argv[1])
with subprocess.Popen([tool, "uninstall"], stdin=subprocess.PIPE, stderr=subprocess.PIPE, text=True) as child:
    assert str(tool.resolve()) in child.stderr.readline()
    assert "[y/N]" in child.stderr.readline()
    original = tool.rename(tool.with_suffix(".old"))
    tool.write_text("replacement")
    child.communicate("y\n", timeout=10)
    assert child.returncode != 0 and tool.read_text() == "replacement"
    original.replace(tool)
PYTEST
"$tool" uninstall -y
[[ ! -e $tool ]]
echo 'PASS: HTTP reload through the installed binary and final uninstall'
