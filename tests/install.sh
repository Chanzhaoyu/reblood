#!/usr/bin/env bash
# Exercise the packaged installer against an ephemeral loopback server.
set -euo pipefail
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
sha256() {
    if command -v sha256sum >/dev/null; then sha256sum "$@"
    else shasum -a 256 "$@"
    fi
}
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
dest="$tmp/安装 目录"
tool="$dest/reblood"
installer=(sh "$assets/install.sh" --local-port "$port" --dir "$dest" --version "$version")
reject() {
    local reason=$1
    shift
    if "$@" >"$tmp/log" 2>&1; then echo "Unexpected success: $reason" >&2; exit 1; fi
    grep -F "$reason" "$tmp/log" || { cat "$tmp/log"; exit 1; }
    cmp "$tool" "$tmp/old/reblood"
    [[ -x $tool && -z $(find "$dest" -name '.reblood-install.*') ]]
}
(cd "$tmp/project" && sh -s -- --local-port "$port" --project <"$assets/install.sh")
tar -xOzf "$site/$archive" reblood | cmp - "$tmp/project/bin/reblood"
HOME="$tmp/home" sh -s -- --local-port "$port" <"$assets/install.sh"
[[ $("$tmp/home/.local/bin/reblood" --version) == "reblood $version" ]]
unlink "$tmp/home/.local/bin/reblood"
[[ ! -e $tmp/home/.local/bin/reblood ]]
echo 'PASS: fresh install and uninstall'
mkdir -p "$dest"
cp "$tmp/old/reblood" "$tool"
touch "$tmp/www/truncate"
reject 'curl: (18)' "${installer[@]}"
unlink "$tmp/www/truncate"
reject 'Pinned SHA-256 mismatch' "${installer[@]}" --sha256 "$(printf '%064d' 0)"
printf 'corruption' >>"$site/$archive"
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
bash prototypes/run.sh "$tool"
unlink "$tool"
[[ ! -e $tool ]]
echo 'PASS: HTTP reload through the installed binary and final uninstall'
