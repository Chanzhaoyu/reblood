#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root=$PWD
cli=${1:-}
tmp=$(mktemp -d)
log=$tmp/log
touch "$log"
monitor=
groups() { awk '/^(build|started) [0-9]+$/{print $2}' "$log"; }
cleanup() {
    rc=$?
    trap - EXIT INT TERM
    set +e
    if [[ -n $monitor ]]; then
        kill -TERM "$monitor" 2>/dev/null
        sleep 1
        kill -KILL "$monitor" 2>/dev/null
        wait "$monitor" 2>/dev/null
    fi
    if ((rc)); then
        cat "$log"
        for g in $(groups); do
            if ps -axo pgid=,command= | awk -v g="$g" -v t="$tmp/" '$1==g && index($0,t){hit=1} END{exit !hit}'; then
                kill -KILL -- "-$g" 2>/dev/null
            fi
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
gone() { ! kill -0 "$1" 2>/dev/null; }
empty_group() { ! kill -0 -- "-$1" 2>/dev/null; }
http() { curl --noproxy '*' -fsS --max-time 1 "http://127.0.0.1:$port/" 2>/dev/null; }
ready() {
    pid=$(awk '/^started /{print $2}' "$log"|tail -1)
    [[ -n $pid && $(http) == "$1 $pid" ]]
}
worker_ready() {
    worker=$(awk '/^worker /{print $2}' "$log"|tail -1)
    [[ -n $worker && $(ps -o pgid= -p "$worker"|tr -d ' ') == "$pid" ]]
}
verify() {
    until_ok ready "$1"
    until_ok worker_ready
    [[ $(ps -o pgid= -p "$pid"|tr -d ' ') == "$pid" ]]
    echo "HTTP $1 $pid worker $worker port $port"
}
edit() { sed "s/\"A\"/\"$1\"/" "$root/fixture/version.blood" >next; mv next version.blood; }
start() {
    set -m
    if [[ -n $cli ]]; then
        TMPDIR="$tmp" "$cli" >>"$log" 2>&1 &
    else
        "$tmp/probe" "$tmp" "$port" >>"$log" 2>&1 &
    fi
    monitor=$!
    set +m
}
finish() {
    kill -"$1" "$monitor"
    until_ok gone "$monitor"
    wait "$monitor"
    monitor=
    for g in $(groups); do until_ok empty_group "$g"; done
    if [[ -n $cli ]]; then [[ -z $(find "$tmp" -name ".reblood.blood-tmp-*") ]]; fi
    if grep -q "^Cannot confirm exit" "$log"; then return 1; fi
    echo "Clean exit $1"
}
if [[ -z $cli ]]; then (cd probe && blood build --dev -o "$tmp/probe"); fi
cp -R fixture "$tmp/app"
cd "$tmp/app"
port=$((30000+RANDOM%25000))
if [[ -n $cli ]]; then
    sed "s/let args = std.os.args()/let args = std.os.args(); if args.len() == 0 { args.push(\"$port\") }/" main.blood >main.tmp
    mv main.tmp main.blood
fi
start
verify A
if [[ ${2:-} == --stress && -n $cli ]]; then
    sample() {
        local rss files fds
        rss=$(ps -o rss= -p "$monitor" | tr -d ' ')
        files=$(find "$tmp" -path '*/.reblood.blood-tmp-*/*' -type f | wc -l | tr -d ' ')
        fds=$(lsof -nP -p "$monitor" -Ff | grep -c '^f[0-9]')
        echo "sample $1 rss_kib=$rss files=$files fds=$fds"
    }
    sample 0
    for i in {1..100}; do
        old=$pid
        edit "v$i"
        verify "v$i"
        until_ok empty_group "$old"
        if ((i % 10 == 0)); then sample "$i"; fi
    done
    [[ $(grep -c '^started ' "$log") == 101 ]]
    finish INT
    exit 0
fi
a=$pid
edit B
verify B
until_ok empty_group "$a"
b=$pid
! grep -q "^force $a$" "$log" || exit 1
echo 'invalid source' >version.blood
until_ok grep -q '^build failed' "$log"
grep -q syntax_error "$log"
[[ $(http) == "B $b" ]]
echo "Retained B $b"
edit C
verify C
until_ok empty_group "$b"
! grep -q "^force $b$" "$log" || exit 1
c=$pid
mkdir -p new/sub
echo 'namespace demo' >new/sub/extra.blood
if [[ -z $cli ]]; then until_ok grep -q "^change .*extra.blood" "$log"; fi
until_ok grep -q "^force $c" "$log"
until_ok empty_group "$c"
verify C
finish INT
edit A
start
verify A
before=$(grep -c '^started ' "$log")
last=$(grep '^build [0-9]' "$log"|tail -1)
edit B
new_build() {
    line=$(grep '^build [0-9]' "$log"|tail -1)
    [[ $line != "$last" && $(ps -o ppid= -p "${line#build }"|tr -d " ") == "$monitor" ]] && kill -STOP "${line#build }"
}
until_ok new_build
job=${line#build }
[[ $(ps -o pgid= -p "$job"|tr -d ' ') == "$job" ]]
finish TERM
grep -q '^cancel build' "$log"
[[ $(grep -c '^started ' "$log") == "$before" ]]
edit A
start
verify A
finish TERM
cat "$log"
