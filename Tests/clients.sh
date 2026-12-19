#!/bin/bash
# Optional smoke test against installed clients, without registering in a real account.
set -euo pipefail
cli="$1"
[[ "$cli" == /* && -x "$cli" ]] || { echo "Pass the absolute lights path." >&2; exit 2; }
work="$(mktemp -d "$PWD/build/client-test.XXXXXXXX")"
echo "$work"
mkdir -p "$work/project" "$work/claude" "$work/codex" "$work/tmp"
cd "$work/project"
clean() {
  env -i PATH="$PATH" HOME="$work" TMPDIR="$work/tmp" LANG=en_US.UTF-8 \
    CODEX_HOME="$work/codex" CLAUDE_CONFIG_DIR="$work/claude" \
    CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 DISABLE_AUTOUPDATER=1 \
    CHRISTMAS_LIGHTS_HOME="$work/settings" "$@"
}
if command -v claude >/dev/null; then
  clean claude --version
  clean claude mcp add --transport stdio christmas-lights -- "$cli" mcp
  clean claude mcp list > "$work/health.txt" 2>&1
  grep 'christmas-lights' "$work/health.txt"
  grep -Ei 'christmas-lights.*Connected' "$work/health.txt" >/dev/null
  test -f "$work/claude/.claude.json" || test -f "$work/.claude.json"
  clean claude mcp remove christmas-lights
  echo "PASS Claude Code local registration and client handshake"
else echo "SKIP Claude Code not installed"; fi
if command -v codex >/dev/null; then
  clean codex --version
  clean codex mcp add christmas-lights -- "$cli" mcp
  clean codex mcp get christmas-lights --json > "$work/resource.json"
  python3 - "$cli" "$work/resource.json" <<'PY'
import json,sys
s=json.load(open(sys.argv[2]))
assert s["name"]=="christmas-lights" and s["enabled"]
assert s["transport"]["command"]==sys.argv[1] and s["transport"]["args"]==["mcp"]
PY
  test -f "$work/codex/config.toml"
  clean codex mcp remove christmas-lights
  echo "PASS Codex CLI local registration and argument retrieval"
else echo "SKIP Codex CLI not installed"; fi
