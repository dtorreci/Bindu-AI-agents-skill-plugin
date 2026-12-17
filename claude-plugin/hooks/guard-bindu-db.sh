#!/usr/bin/env sh
set -eu

# Reads Claude Code PreToolUse JSON from stdin and blocks direct SQLite access to Bindu runtime DBs.
if command -v python3 >/dev/null 2>&1; then
  exec python3 -c '
import json, re, sys

try:
    payload = json.load(sys.stdin)
except Exception:
    sys.exit(0)

cmd = (payload.get("tool_input") or {}).get("command", "")
if not cmd:
    sys.exit(0)

targets_bindu_db = bool(re.search(r"(bindu_messages\.db|\.bindu/.*/runtime/data/.*\.db)", cmd))
uses_direct_db_tool = bool(re.search(r"\b(sqlite3|sqlite)\b", cmd))

if targets_bindu_db and (uses_direct_db_tool or re.search(r"\b(python3?|cat|strings|hexdump|cp|rm|mv)\b", cmd)):
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": "Direct access to Bindu internal SQLite databases is forbidden. Use bindu-studio CLI (e.g., bindu-studio query, message-samples, solution doctor) or POST /api/v1/messages/sql instead."
        }
    }))
    sys.exit(0)
'
else
  cat >/dev/null
fi
