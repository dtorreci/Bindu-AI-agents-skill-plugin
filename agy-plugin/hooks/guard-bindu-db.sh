#!/usr/bin/env sh
set -eu

# Reads PreToolUse JSON from stdin and blocks direct SQLite access to Bindu runtime DBs.
if command -v python3 >/dev/null 2>&1; then
  exec python3 -c '
import json, re, sys

try:
    payload = json.load(sys.stdin)
except Exception:
    print(json.dumps({"decision": "allow"}))
    sys.exit(0)

cmd = (payload.get("toolCall") or {}).get("args", {}).get("CommandLine", "")
if not cmd:
    print(json.dumps({"decision": "allow"}))
    sys.exit(0)

# Match sqlite3 or direct python/file reads targeting Bindu runtime SQLite DBs
targets_bindu_db = bool(re.search(r"(bindu_messages\.db|\.bindu/.*/runtime/data/.*\.db)", cmd))
uses_direct_db_tool = bool(re.search(r"\b(sqlite3|sqlite)\b", cmd))

if targets_bindu_db and (uses_direct_db_tool or re.search(r"\b(python3?|cat|strings|hexdump|cp|rm|mv)\b", cmd)):
    print(json.dumps({
        "decision": "deny",
        "reason": "Direct access to Bindu internal SQLite databases is forbidden. Use bindu-studio CLI (e.g., bindu-studio query, message-samples, solution doctor) or POST /api/v1/messages/sql instead."
    }))
    sys.exit(0)

print(json.dumps({"decision": "allow"}))
'
else
  cat >/dev/null
  printf '{"decision":"allow"}\n'
fi
