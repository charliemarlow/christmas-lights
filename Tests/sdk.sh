#!/bin/bash
# Optional. Fetches two official npm clients in a temporary test folder.
# The built application and default suite have no npm dependencies.
set -euo pipefail
cd "$(dirname "$0")/.."
cli="${1:-$PWD/build/release/Christmas Lights.app/Contents/MacOS/lights}"
[[ "$cli" == /* && -x "$cli" ]] || { echo 'Pass the absolute lights path.' >&2; exit 2; }
out="$(mktemp -d "$PWD/build/test-sdk.XXXXXXXX")"
trap 'rm -rf "$out"' EXIT
cp Tests/mcp-sdk.mjs "$out/"
cd "$out"
HOME="$out" npm install --ignore-scripts --no-audit --no-fund --no-save --no-package-lock \
    @modelcontextprotocol/sdk@1.32.3 @modelcontextprotocol/client@2.6.0
node mcp-sdk.mjs "$cli"
