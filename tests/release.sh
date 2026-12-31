#!/usr/bin/env bash
# Reject incomplete, mixed-platform or contaminated release staging directories.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
version=$(awk -F'"' '/^[[:space:]]*version:/ {print $2}' package.blood)
hosts=(macos-arm64 linux-x86_64 linux-arm64 windows-x86_64)
make_dir() {
    mkdir -p "$1"
    sh scripts/release-installer.sh "$version" >"$1/install.sh"
    for host in "${hosts[@]}"; do
        printf 'native %s binary\n' "$host" >"$tmp/reblood"
        chmod 755 "$tmp/reblood"
        cp LICENSE "$tmp/LICENSE"
        binary=reblood
        if [[ $host == windows-x86_64 ]]; then binary=reblood.exe; cp "$tmp/reblood" "$tmp/$binary"; fi
        tar -czf "$1/reblood-$version-$host.tar.gz" -C "$tmp" "$binary" LICENSE
    done
}
reject() {
    local reason=$1
    shift
    if "$@" >"$tmp/log" 2>&1; then echo "Unexpected package success: $reason" >&2; exit 1; fi
}
make_dir "$tmp/good"
bash scripts/assemble-release.sh "$tmp/good" >"$tmp/log"
[[ $(find "$tmp/good" -maxdepth 1 -type f | wc -l | tr -d ' ') == 8 ]]
sh scripts/homebrew-cask.sh "$tmp/good/reblood.rb" >"$tmp/cask.rb"
grep -Fq "version \"$version\"" "$tmp/cask.rb"
for host in "${hosts[@]}"; do
    archive=reblood-$version-$host.tar.gz
    hash=$(awk -v file="$archive" '$2 == file { print $1 }' "$tmp/good/SHA256SUMS.txt")
    if [[ $host == windows-x86_64 ]]; then
        [[ $(tar -tzf "$tmp/good/$archive" | LC_ALL=C sort | tr '\n' ' ') == 'LICENSE reblood.exe ' ]]
        [[ -n $hash ]]
        continue
    fi
    if [[ $host == macos-arm64 ]]; then grep -Fq "sha256 \"$hash\"" "$tmp/cask.rb"; fi
    grep -Fq "/v$version/$archive" "$tmp/good/reblood.rb"
    grep -Fq "sha256 \"$hash\"" "$tmp/good/reblood.rb"
    [[ $(tar -tzf "$tmp/good/$archive" | LC_ALL=C sort | tr '\n' ' ') == 'LICENSE reblood ' ]]
    [[ $(grep -c "  $archive\$" "$tmp/good/SHA256SUMS.txt") == 1 ]]
done
[[ $(wc -l <"$tmp/good/SHA256SUMS.txt" | tr -d ' ') == 7 ]]
cmp "$tmp/reblood.exe" "$tmp/good/reblood.exe"
grep -Eq '^[[:xdigit:]]{64}  reblood[.]exe$' "$tmp/good/SHA256SUMS.txt"
echo 'PASS: four independent archives and relative combined checksums'

cp -R "$tmp/good" "$tmp/missing"
rm "$tmp/missing/reblood-$version-linux-arm64.tar.gz"
reject 'missing platform' bash scripts/assemble-release.sh "$tmp/missing"
grep -F "Missing or invalid reblood-$version-linux-arm64.tar.gz" "$tmp/log" >/dev/null

cp -R "$tmp/good" "$tmp/extra"
printf 'runtime payload\n' >"$tmp/std-store"
printf 'runtime payload\n' >"$tmp/LICENSE"
tar -czf "$tmp/extra/reblood-$version-linux-x86_64.tar.gz" -C "$tmp" reblood LICENSE std-store
reject 'extra runtime entry' bash scripts/assemble-release.sh "$tmp/extra"
grep -F 'Unexpected archive contents for linux-x86_64' "$tmp/log" >/dev/null

cp -R "$tmp/good" "$tmp/installer"
printf '# changed\n' >>"$tmp/installer/install.sh"
reject 'modified installer' bash scripts/assemble-release.sh "$tmp/installer"
grep -F 'Installer differs from the source tree' "$tmp/log" >/dev/null
echo 'PASS: incomplete sets, extra runtime entries and installer drift rejected'

cp -R "$tmp/good" "$tmp/stray"
touch "$tmp/stray/old.tar.gz"
reject 'extra published archive' bash scripts/assemble-release.sh "$tmp/stray"
grep -Fq 'Unexpected extra archive' "$tmp/log"

cp -R "$tmp/good" "$tmp/bad-license"
tar -czf "$tmp/bad-license/reblood-$version-linux-arm64.tar.gz" -C "$tmp" reblood LICENSE
reject 'incorrect license' bash scripts/assemble-release.sh "$tmp/bad-license"
grep -Fq 'Unexpected license' "$tmp/log"

if command -v shasum >/dev/null; then
    mkdir "$tmp/fallback"
    ln -s "$(command -v shasum)" "$tmp/fallback/shasum"
    source scripts/sha256.sh
    hash=$(printf abc | PATH="$tmp/fallback" sha256)
    [[ $hash == 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad  -' ]]
fi
echo 'PASS: archive set, license and SHA-256 checks'
