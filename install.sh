#!/bin/sh
# Download only from a repository you trust. Local HTTP is for rehearsals.
set -eu
die() { printf 'reblood: %s\n' "$*" >&2; exit 1; }
usage() {
    echo '用法 sh install.sh --source [--project | --dir DIR]'
    echo '     sh install.sh [--version X.Y.Z] [--repo OWNER/REPO] [--project | --dir DIR] [--sha256 HASH]'
    echo '       sh install.sh --local-port PORT --version X.Y.Z [--dir DIR] [--sha256 HASH]'
}
release_version=
main() {
version=
repo=
port=
pin=
dest=
source_dir=
while [ "$#" -gt 0 ]; do
    case "$1" in
        --source) source_dir=$(cd "$(dirname "$0")" && pwd -P); shift ;;
        --project) [ -z "$dest" ] || die '只能指定一个安装目录'; dest=./bin; shift ;;
        --help) usage; exit 0 ;;
        --version|--dir|--repo|--local-port|--sha256)
            [ "$#" -ge 2 ] && [ -n "$2" ] || die "Missing value for $1"
            case "$2" in -*) die "Missing value for $1" ;; esac
            case "$1" in
                --version) version=${2#v}; [ -n "$version" ] || die "Invalid version" ;;
                --dir) [ -z "$dest" ] || die '只能指定一个安装目录'; dest=$2 ;;
                --repo) repo=$2 ;;
                --local-port) port=$2 ;;
                --sha256) pin=$2 ;;
            esac
            shift 2 ;;
        *) usage >&2; die "Unknown option: $1" ;;
    esac
done
if [ -n "$source_dir" ]; then
    [ -z "$version$repo$port$pin" ] || die '--source 不能与下载参数一起使用'
    version=$(awk -F'"' '/^[[:space:]]*version:/ {print $2}' "$source_dir/package.blood")
fi
# Packaging pins this fallback to the release containing this installer.
version=${version:-$release_version}
case "$version" in ''|*[!0-9.]*) die 'Expected a stable version X.Y.Z' ;; esac
printf '%s\n' "$version" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$' || die 'Invalid version'
os=$(uname -s)
arch=$(uname -m)
case "$os-$arch" in
    Darwin-arm64) host=macos-arm64 ;;
    Linux-x86_64) host=linux-x86_64 ;;
    Linux-aarch64|Linux-arm64) host=linux-arm64 ;;
    *) die "Unsupported platform: $os $arch" ;;
esac
if [ -n "$port" ]; then
    [ -z "$repo" ] || die 'Choose either --repo or --local-port'
    case "$port" in *[!0-9]*) die 'Invalid local port' ;; esac
    [ "$port" -gt 0 ] && [ "$port" -le 65535 ] || die 'Invalid local port'
    base="http://127.0.0.1:$port/v$version"
else
    repo=${repo:-Chanzhaoyu/reblood}
    case "$repo" in ''|*[!A-Za-z0-9._/-]*) die 'Specify --repo OWNER/REPO' ;; esac
    printf '%s\n' "$repo" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9_][A-Za-z0-9_.-]*$' || die 'Invalid repository'
    base="https://github.com/$repo/releases/download/v$version"
fi
download() {
    if [ -n "$port" ]; then
        curl -q --noproxy '*' --proto '=http' --max-time 15 -fsS "$base/$1" -o "$tmp/$1"
    else
        curl -q --proto '=https' --proto-redir '=https' --max-time 120 -fsSL "$base/$1" -o "$tmp/$1"
    fi
}
[ -n "$dest" ] || dest="${HOME:?Set HOME or use --dir}/.local/bin"
case "$dest" in /*) ;; *) dest="$PWD/$dest" ;; esac
mkdir -p "$dest"
target="$dest/reblood"
[ ! -L "$target" ] || die "Refusing to overwrite a symlink: $target"
[ ! -e "$target" ] || [ -f "$target" ] || die "Not a regular file: $target"
tmp=$(mktemp -d "$dest/.reblood-install.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
if [ -n "$source_dir" ]; then
    (cd "$source_dir" && blood pkg fetch && blood --frozen build --release -o "$tmp/reblood")
else
    archive="reblood-$version-$host.tar.gz"
    download SHA256SUMS.txt
    expected=$(awk -v name="$archive" '
        $2 == name {
            if (NF != 2 || length($1) != 64 || $1 ~ /[^0-9a-f]/) bad=1
            count++
            hash=$1
        }
        END { if (bad || count != 1) exit 1; print hash }
    ' "$tmp/SHA256SUMS.txt") || die 'Missing, invalid or duplicate SHA-256 entry'
    [ -z "$pin" ] || [ "$expected" = "$pin" ] || die 'Pinned SHA-256 mismatch'
    download "$archive"
    if command -v sha256sum >/dev/null 2>&1; then
        (cd "$tmp" && printf '%s  %s\n' "$expected" "$archive" | sha256sum -c -) || die 'Archive SHA-256 mismatch'
    elif command -v shasum >/dev/null 2>&1; then
        (cd "$tmp" && printf '%s  %s\n' "$expected" "$archive" | shasum -a 256 -c -) || die 'Archive SHA-256 mismatch'
    else
        die 'sha256sum or shasum is required'
    fi
    # Stream only the binary to a private file on the destination filesystem.
    tar -xOzf "$tmp/$archive" reblood >"$tmp/reblood"
fi
chmod 755 "$tmp/reblood"
actual=$("$tmp/reblood" --version) || die 'Cannot run candidate'
[ "$actual" = "reblood $version" ] || die 'Unexpected binary version'
mv -f "$tmp/reblood" "$target"
printf 'Installed %s at %s\n' "$actual" "$target"
}
main "$@"
