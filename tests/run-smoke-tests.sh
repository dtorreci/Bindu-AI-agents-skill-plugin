#!/usr/bin/env sh
set -eu

REPO_ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
PASS=0
FAIL=0

ok() {
  PASS=$((PASS + 1))
  printf 'PASS: %s\n' "$1"
}

fail() {
  FAIL=$((FAIL + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

if ! command -v python3 >/dev/null 2>&1; then
  printf 'ERROR: python3 is required to run smoke tests.\n' >&2
  exit 1
fi

# 1. Validate JSON manifests and configs
for f in \
  ".claude-plugin/marketplace.json" \
  "agy-plugin/plugin.json" \
  "agy-plugin/mcp_config.json" \
  "agy-plugin/hooks.json" \
  "claude-plugin/.claude-plugin/plugin.json" \
  "claude-plugin/.mcp.json" \
  "claude-plugin/hooks/hooks.json" \
  "codex-plugin/.codex-plugin/plugin.json"
do
  if python3 -m json.tool "$REPO_ROOT/$f" >/dev/null 2>&1; then
    ok "JSON valid: $f"
  else
    fail "JSON invalid: $f"
  fi
done

# 2. Check executable bits on scripts and hooks
for f in \
  "agy-plugin/hooks/guard-bindu-db.sh" \
  "agy-plugin/scripts/run-bindu-mcp.sh" \
  "claude-plugin/hooks/guard-bindu-db.sh" \
  "claude-plugin/scripts/run-bindu-mcp.sh" \
  "codex-plugin/scripts/run-bindu-mcp.sh"
do
  if [ -x "$REPO_ROOT/$f" ]; then
    ok "executable: $f"
  else
    fail "not executable: $f"
  fi
done

# 3. Test agy-plugin guard hook
agy_hook="$REPO_ROOT/agy-plugin/hooks/guard-bindu-db.sh"
out="$(printf '{"toolCall":{"args":{"CommandLine":"sqlite3 ~/.bindu/root/runtime/data/bindu_messages.db \\".tables\\""}}}' | "$agy_hook")"
if printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); sys.exit(0 if d.get("decision")=="deny" else 1)'; then
  ok "agy hook denies sqlite3 on bindu_messages.db"
else
  fail "agy hook did not deny sqlite3: $out"
fi

out="$(printf '{"toolCall":{"args":{"CommandLine":"python3 -c \\"import sqlite3\\" ~/.bindu/root/runtime/data/other.db"}}}' | "$agy_hook")"
if printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); sys.exit(0 if d.get("decision")=="deny" else 1)'; then
  ok "agy hook denies python3 on runtime/data/*.db"
else
  fail "agy hook did not deny python3: $out"
fi

out="$(printf '{"toolCall":{"args":{"CommandLine":"bindu-studio solution list"}}}' | "$agy_hook")"
if printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); sys.exit(0 if d.get("decision")=="allow" else 1)'; then
  ok "agy hook allows bindu-studio solution list"
else
  fail "agy hook did not allow bindu-studio: $out"
fi

# 4. Test claude-plugin guard hook
claude_hook="$REPO_ROOT/claude-plugin/hooks/guard-bindu-db.sh"
out="$(printf '{"tool_input":{"command":"sqlite3 ~/.bindu/root/runtime/data/bindu_messages.db \\".tables\\""}}' | "$claude_hook")"
if printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); h=d.get("hookSpecificOutput",{}); sys.exit(0 if h.get("permissionDecision")=="deny" else 1)'; then
  ok "claude hook denies sqlite3 on bindu_messages.db"
else
  fail "claude hook did not deny sqlite3: $out"
fi

out="$(printf '{"tool_input":{"command":"cat ~/.bindu/root/runtime/data/bindu_messages.db"}}' | "$claude_hook")"
if printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); h=d.get("hookSpecificOutput",{}); sys.exit(0 if h.get("permissionDecision")=="deny" else 1)'; then
  ok "claude hook denies cat on bindu_messages.db"
else
  fail "claude hook did not deny cat: $out"
fi

out="$(printf '{"tool_input":{"command":"bindu-studio solution list"}}' | "$claude_hook")"
if [ -z "$out" ]; then
  ok "claude hook allows bindu-studio solution list"
else
  fail "claude hook unexpectedly emitted output for allowed command: $out"
fi

# 5. Test MCP launcher clean failure when Bindu is missing
tmp_home="$(mktemp -d)"
trap 'rm -rf "$tmp_home"' EXIT
for plugin in agy-plugin claude-plugin codex-plugin; do
  launcher="$REPO_ROOT/$plugin/scripts/run-bindu-mcp.sh"
  stdout_file="$tmp_home/out"
  stderr_file="$tmp_home/err"
  set +e
  env -i PATH=/usr/bin:/bin HOME="$tmp_home" BINDU_MCP_PLUGIN="$tmp_home/missing" "$launcher" >"$stdout_file" 2>"$stderr_file"
  rc=$?
  set -e
  if [ "$rc" -eq 127 ] && [ ! -s "$stdout_file" ] && [ -s "$stderr_file" ]; then
    ok "$plugin launcher exits 127 with empty stdout when Bindu is missing"
  else
    fail "$plugin launcher unexpected missing-Bindu behavior (rc=$rc)"
  fi
done

# 6. Test MCP launcher initialize + tools/list if Bindu is installed locally
for plugin in agy-plugin claude-plugin codex-plugin; do
  launcher="$REPO_ROOT/$plugin/scripts/run-bindu-mcp.sh"
  if env "$launcher" </dev/null >/dev/null 2>&1; then
    if python3 - "$launcher" <<'PY'
import json, subprocess, sys

expected = {
    "cel_reactor_dry_run",
    "cel_reactor_validate",
    "run_advisor",
    "run_iso_audit",
    "semantic_reactor_dry_run",
    "solution_validate",
    "validate_message_types",
}
p = subprocess.Popen(
    [sys.argv[1]],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    text=True,
)
found = set()
try:
    for msg in [
        {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {"protocolVersion": "2024-11-05", "capabilities": {}, "clientInfo": {"name": "smoke-test", "version": "1.0"}}},
        {"jsonrpc": "2.0", "method": "notifications/initialized", "params": {}},
        {"jsonrpc": "2.0", "id": 2, "method": "tools/list", "params": {}},
    ]:
        p.stdin.write(json.dumps(msg) + "\n")
        p.stdin.flush()
        if "id" in msg:
            line = p.stdout.readline()
            resp = json.loads(line)
            if msg["id"] == 2:
                found = {t.get("name") for t in resp.get("result", {}).get("tools", [])}
finally:
    if p.stdin:
        p.stdin.close()
    p.wait(timeout=5)

sys.exit(0 if expected.issubset(found) else 1)
PY
    then
      ok "$plugin launcher serves all 7 MCP tools"
    else
      fail "$plugin launcher did not return expected 7 MCP tools"
    fi
  else
    printf 'SKIP: %s MCP live test (Bindu not found in default paths)\n' "$plugin"
  fi
done

printf '\nSummary: %d passed, %d failed\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
