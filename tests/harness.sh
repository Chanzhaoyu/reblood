#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
cli=${1:-$PWD/reblood}
tmp=$(mktemp -d)
monitor=
log=$tmp/output
touch "$log"
cleanup() {
    rc=$?
    trap - EXIT INT TERM
    set +e
    if [[ -n ${sibling:-} ]]; then kill -TERM "$sibling" 2>/dev/null; fi
    if [[ -n $monitor ]]; then
        kill -TERM "$monitor" 2>/dev/null
        for _ in {1..70}; do kill -0 "$monitor" 2>/dev/null || break; sleep .05; done
        kill -KILL "$monitor" 2>/dev/null
        wait "$monitor" 2>/dev/null
    fi
    if ((rc)); then
        cat "$log"
        if [[ -n ${runner:-} ]] && ps -p "$runner" -o command= | grep -Fq "$tmp/.k2-"; then kill -KILL "$runner"; fi
        ps -axo pgid=,command= | awk -v t="$tmp/" 'index($0,t) && /\.reblood\.blood-tmp-/ {print $1}' |
        while read -r g; do
            grep -Eq "^(build|test|started) $g$" "$log" && kill -KILL -- "-$g" 2>/dev/null
        done
    fi
    rm -rf "$tmp"
    exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
until_ok() {
    local end=$((SECONDS+30))
    until "$@"; do
        if ((SECONDS>=end)); then echo "Timeout: $*"; return 1; fi
        sleep .04
    done
}
start() {
    set -m
    TMPDIR="$tmp" "$cli" "$@" >>"$log" 2>&1 &
    monitor=$!
    set +m
}
gone() { ! kill -0 "$1" 2>/dev/null; }
finish() {
    kill -INT "$monitor"
    until_ok gone "$monitor"
    wait "$monitor"
    monitor=
    [[ -z $(find "$tmp" -name '.reblood.blood-tmp-*') ]]
}
