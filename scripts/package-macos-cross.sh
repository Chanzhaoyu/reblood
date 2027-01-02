#!/usr/bin/env bash
# Cross-build the Apple Silicon archive with official Blood and pinned Zig.
set -euo pipefail
source "$(dirname "$0")/sha256.sh"
die() { echo "package-macos-cross: $*" >&2; exit 1; }
[[ $# == 2 ]] || die 'Usage: bash scripts/package-macos-cross.sh vX.Y.Z NEW_OUTPUT_DIR'
tag=$1
[[ $tag =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || die 'Expected a stable version tag'
version=${tag#v}
[[ $(uname -s)-$(uname -m) == Linux-x86_64 ]] || die 'macOS cross packaging requires x86_64 Linux'
out=${2%/}
[[ -n $out ]] || die 'Choose a new output directory'
[[ $out == /* ]] || out="$PWD/$out"
[[ ! -e $out && ! -L $out ]] || die 'Choose a new output directory'
cd "$(dirname "$0")/.."
[[ $(awk -F'"' '/^[[:space:]]*version:/ { print $2 }' package.blood) == "$version" ]] || die 'Tag differs from package.blood'
blood --version | grep -F 'blood 0.0.30 '
zig=$(command -v zig) || die 'Run scripts/setup-zig.sh first'
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cat >"$tmp/zig-cc" <<'SH'
#!/usr/bin/env bash
if [[ ${1:-} == --version ]]; then
  exec "$REBLOOD_ZIG" cc --version
fi
args=()
while (( $# )); do
  # Zig 0.17.1 cannot apply Blood's optional Mach-O symbol ordering.
  if [[ $1 == -Xlinker && ${2:-} == -order_file && ${3:-} == -Xlinker && -n ${4:-} ]]; then
    shift 4
    continue
  fi
  arg=$1
  shift
  case "$arg" in
    --|--target=*) ;;
    -mcpu=apple-*)
      cpu=${arg#-mcpu=}
      args+=("-mcpu=${cpu/-/_}")
      ;;
    *) args+=("$arg") ;;
  esac
done
exec "$REBLOOD_ZIG" cc -target aarch64-macos.15.0 "${args[@]}"
SH
chmod +x "$tmp/zig-cc"
export REBLOOD_ZIG="$zig"
export BLOOD_CC="$tmp/zig-cc"
export MACOSX_DEPLOYMENT_TARGET=15.0
blood pkg fetch
blood --frozen build --release --target aarch64-apple-darwin -o "$tmp/reblood"
python3 - "$tmp/reblood" <<'PY'
import struct
import sys

with open(sys.argv[1], "rb") as binary:
    header = struct.unpack("<IiiIIIII", binary.read(32))
    magic, cpu, subtype, kind, commands, size, flags, reserved = header
    assert magic == 0xFEEDFACF and cpu == 0x0100000C and kind == 2, "Expected an arm64 macOS executable"
    minimum = None
    for _ in range(commands):
        position = binary.tell()
        command, command_size = struct.unpack("<II", binary.read(8))
        if command == 0x32:
            platform, minimum, sdk = struct.unpack("<III", binary.read(12))
            assert platform == 1, "Expected a macOS build command"
        binary.seek(position + command_size)
    assert minimum is not None and minimum >> 16 == 15, "Expected macOS 15 deployment target"
PY
cp LICENSE "$tmp/LICENSE"
sh scripts/release-installer.sh "$version" >"$tmp/install.sh"
archive="reblood-$version-macos-arm64.tar.gz"
(
  cd "$tmp"
  COPYFILE_DISABLE=1 tar --owner=0 --group=0 --numeric-owner --no-xattrs --no-acls \
    -czf "$archive" reblood LICENSE
  sha256 "$archive" install.sh >SHA256SUMS.txt
  sha256 -c SHA256SUMS.txt
)
mkdir "$out"
cp "$tmp/$archive" "$tmp/install.sh" "$tmp/SHA256SUMS.txt" "$out/"
echo "Prepared macos-arm64 in $out"
