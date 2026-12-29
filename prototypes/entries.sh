#!/bin/bash
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
run() {
    local want=$1 rc=0
    shift
    echo "+ blood build --dev $*"
    blood build --dev "$@" || rc=$?
    echo "exit $rc"
    [[ $rc == "$want" ]]
}
echo 'Package { name: "demo" }' > package.blood
echo 'namespace demo
pub fn main() -> u8 { 11 }' > main.blood
run 2 -o "$tmp/one"
run 0 demo.main -o "$tmp/one"
echo 'namespace demo.other
pub fn main() -> u8 { 22 }' > other.blood
run 2 -o "$tmp/two"
run 0 demo.other.main -o "$tmp/explicit"
echo 'Package { name: "demo", entry: "demo.main" }' > package.blood
run 0 -o "$tmp/default"
run 0 demo.other.main -o "$tmp/override"
echo 'Package { name: "demo" }' > package.blood
rm other.blood
echo 'namespace demo
pub fn lib() {}' > main.blood
run 2 -o "$tmp/none"
for pair in one:11 explicit:22 default:11 override:22; do
    rc=0
    "$tmp/${pair%:*}" || rc=$?
    echo "${pair%:*} returned $rc"
    [[ $rc == "${pair#*:}" ]]
done
