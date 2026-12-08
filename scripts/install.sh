#!/bin/sh
set -eu

repo=$(cd "$(dirname "$0")/.." && pwd)
dest=${DEST:-/bin/inei}

build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT

g++ -O2 -std=c++20 "$repo/daemons/battery.cpp" -o "$build/battery" $(pkg-config --cflags --libs libsystemd)
sudo install -Dm755 "$build/battery" "$dest/battery"

echo "installed $dest/battery"