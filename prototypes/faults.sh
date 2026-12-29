#!/usr/bin/env bash
# Linux fault injection: a real inotify queue overflow and a fatal watcher I/O error.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
cli=${1:-}
[[ -n $cli ]] || { echo "Usage: bash prototypes/faults.sh /absolute/path/to/reblood" >&2; exit 2; }
[[ $cli == /* && -x $cli ]] || { echo "Candidate must be an absolute executable path" >&2; exit 2; }
[[ $(uname -s) == Linux ]] || { echo "Fault injection requires Linux" >&2; exit 2; }
for tool in blood curl clang perl ps; do
    command -v "$tool" >/dev/null || { echo "Missing test dependency: $tool" >&2; exit 2; }
done
tmp=$(mktemp -d)
monitor=
log=
port=
cleanup() {
    local rc=$?
    trap - EXIT INT TERM
    set +e
    if [[ -n $monitor ]]; then
        kill -CONT "$monitor" 2>/dev/null
        kill -TERM "$monitor" 2>/dev/null
        for _ in {1..50}; do
            state=$(ps -o stat= -p "$monitor" 2>/dev/null | tr -d '[:space:]')
            [[ -z $state || $state == Z* ]] && break
            sleep .04
        done
        kill -KILL "$monitor" 2>/dev/null
        wait "$monitor" 2>/dev/null
    fi
    for file in "$tmp"/*/log; do
        [[ -f $file ]] || continue
        while read -r g; do
            [[ -n $g ]] || continue
            if ps -axo pgid=,command= | awk -v g="$g" -v t="$tmp/" '$1==g && index($0,t){hit=1} END{exit !hit}'; then
                kill -KILL -- "-$g" 2>/dev/null
            fi
        done < <(awk '/^(build|test|started) [0-9]+$/{print $2}' "$file")
    done
    rm -rf "$tmp"
    exit "$rc"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
until_ok() {
    local label=$1 end=$((SECONDS+30))
    shift
    until "$@"; do
        if ((SECONDS>=end)); then echo "Timeout: $label"; return 1; fi
        sleep .04
    done
}
group_gone() { ! kill -0 -- "-$1" 2>/dev/null; }
all_groups_gone() {
    local g
    while read -r g; do
        [[ -z $g ]] || group_gone "$g" || return 1
    done < <(awk '/^(build|test|started) [0-9]+$/{print $2}' "$log")
}
port_free() {
    perl -MIO::Socket::INET -e 'my $s=IO::Socket::INET->new(LocalAddr=>"127.0.0.1", LocalPort=>shift, Listen=>1, ReuseAddr=>1) or die "$!\n";' "$1"
}
stopped() {
    local state
    state=$(ps -o stat= -p "$1" 2>/dev/null | tr -d '[:space:]')
    [[ $state == T* ]]
}
monitor_finished() {
    local state
    state=$(ps -o stat= -p "$monitor" 2>/dev/null | tr -d '[:space:]')
    [[ -z $state || $state == Z* ]]
}
collect_monitor() {
    local rc
    set +e
    wait "$monitor"
    rc=$?
    set -e
    monitor=
    return "$rc"
}
stop_monitor() {
    kill -TERM "$monitor"
    until_ok 'ReBlood exit after SIGTERM' monitor_finished
    collect_monitor
}
http() { curl --noproxy '*' -fsS --max-time 1 "http://127.0.0.1:$port/" 2>/dev/null; }
ready() {
    pid=$(awk '/^started /{print $2}' "$log" | tail -1)
    [[ -n $pid && $(http) == "$1 $pid" ]]
}
edit() {
    sed "s/\"A\"/\"$2\"/" "$root/fixture/version.blood" >"$1/next"
    mv "$1/next" "$1/version.blood"
}
start_reblood() {
    local app=$1
    shift
    set -m
    (
        cd "$app"
        exec env TMPDIR="$tmp/$case/tmp" "$@" "$cli" -- "$port"
    ) >>"$log" 2>&1 &
    monitor=$!
    set +m
}
show_failure() {
    echo "$1 failed; captured output follows" >&2
    [[ -n $log && -f $log ]] && cat "$log" >&2
}

overflow_case() {
    case=overflow
    mkdir -p "$tmp/$case/tmp" "$tmp/$case/app/flood"
    cp -R "$root/fixture/." "$tmp/$case/app/"
    log="$tmp/$case/log"
    touch "$log"
    port=$((30000 + RANDOM % 20000))
    start_reblood "$tmp/$case/app"
    until_ok 'initial HTTP A' ready A || { show_failure 'overflow setup'; return 1; }
    local old=$pid
    echo "overflow setup HTTP A $old port $port"
    kill -STOP "$monitor"
    until_ok 'paused ReBlood' stopped "$monitor" || { show_failure 'overflow stop'; return 1; }
    [[ $(http) == "A $old" ]] || { show_failure 'HTTP while ReBlood is paused'; return 1; }

    local limit files
    limit=$(cat /proc/sys/fs/inotify/max_queued_events)
    files=$((limit + 1024))
    perl -e '
        my ($dir, $count) = @ARGV;
        for my $i (1..$count) {
            open(my $file, ">", "$dir/f$i") or die "$dir/f$i: $!\n";
            print {$file} "x" or die "$dir/f$i: $!\n";
            close($file) or die "$dir/f$i: $!\n";
        }
    ' "$tmp/$case/app/flood" "$files"
    # This save happens after the unread queue is already full, so its event is dropped.
    edit "$tmp/$case/app" B
    kill -CONT "$monitor"
    until_ok 'kernel overflow notice' grep -q '^Watch overflow. Rescanning and scheduling a fresh run.$' "$log" || { show_failure 'overflow notice'; return 1; }
    until_ok 'latest HTTP B after rescan' ready B || { show_failure 'overflow recovery'; return 1; }
    local new=$pid
    [[ $new != "$old" ]]
    until_ok 'old HTTP group gone' group_gone "$old" || { show_failure 'overflow old group'; return 1; }
    [[ $(http) == "B $new" ]]
    echo "PASS: real inotify overflow recovered latest HTTP B $new (was A $old, queue limit $limit, files $files)"
    stop_monitor || { show_failure 'overflow termination'; return 1; }
    until_ok 'overflow groups gone' all_groups_gone || { show_failure 'overflow cleanup'; return 1; }
    [[ -z $(find "$tmp/$case/tmp" -name '.reblood.blood-tmp-*' -print -quit) ]]
    port_free "$port"
    rm -rf "$tmp/$case/app/flood"
    monitor=
    log=
}

fatal_case() {
    case=fatal
    mkdir -p "$tmp/$case/tmp" "$tmp/$case/app"
    cp -R "$root/fixture/." "$tmp/$case/app/"
    log="$tmp/$case/log"
    touch "$log"
    local so="$tmp/fault_read.so" trigger="$tmp/$case/trigger"
    clang -shared -fPIC -O2 -Wall -Wextra -Werror -o "$so" "$root/fault_read.c" -ldl
    port=$((50000 + RANDOM % 10000))
    start_reblood "$tmp/$case/app" "LD_PRELOAD=$so" "REBLOOD_FAULT_TRIGGER=$trigger"
    until_ok 'initial HTTP A' ready A || { show_failure 'fatal setup'; return 1; }
    local old=$pid
    echo "fatal setup HTTP A $old port $port"
    : >"$trigger"
    edit "$tmp/$case/app" B
    until_ok 'fatal watcher exit' monitor_finished || { show_failure 'fatal exit'; return 1; }
    local rc
    if collect_monitor; then rc=0; else rc=$?; fi
    ((rc != 0)) || { show_failure 'fatal exit status'; return 1; }
    grep -E '^reblood: .*inotify' "$log" || { show_failure 'fatal diagnostic'; return 1; }
    [[ $(grep -c '^started ' "$log") == 1 ]]
    [[ $(grep -c '^build ' "$log") == 1 ]]
    until_ok 'fatal app group gone' group_gone "$old" || { show_failure 'fatal cleanup'; return 1; }
    until_ok 'fatal port reusable' port_free "$port" || { show_failure 'fatal port'; return 1; }
    [[ -z $(find "$tmp/$case/tmp" -name '.reblood.blood-tmp-*' -print -quit) ]]
    echo "PASS: unrecoverable inotify read error exited $rc, made no rebuild, stopped HTTP A $old and freed port $port"
    monitor=
    log=
}

overflow_case
fatal_case
