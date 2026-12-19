#!/bin/bash
# No installed app, system saver host or user preference files involved.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
tmp="$(mktemp -d "$PWD/build/sky-cost.XXXXXXXX")"
trap 'rm -rf "$tmp"' EXIT
xcrun swiftc -swift-version 5 -O -whole-module-optimization -D SAVER Shared/*.swift Diagnostics/SkyCost.swift -o "$tmp/sky-cost"
CHRISTMAS_LIGHTS_HOME="$tmp/isolated" "$tmp/sky-cost"
