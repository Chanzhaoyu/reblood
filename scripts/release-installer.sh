#!/bin/sh
set -eu
# Pin the script delivered by releases/latest to its own matching archives.
sed "s/^release_version=$/release_version=$1/" install.sh
