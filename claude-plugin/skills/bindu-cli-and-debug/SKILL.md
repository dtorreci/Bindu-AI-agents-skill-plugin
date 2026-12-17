---
name: bindu-cli-and-debug
description: >-
  Use when inspecting, querying, or troubleshooting a Bindu (1.0.9+) node,
  mesh, plugin, reactor, or message flow using bindu-studio and the official
  REST SQL API without touching internal SQLite files.
---

# Bindu CLI & Diagnostics Runbook

Use this workflow to inspect or debug any Bindu 1.0.9+ runtime safely through official mechanisms.

## 1. Check Version, Lifecycle & Mesh Health

```bash
bindu-studio --version
bindu-studio lifecycle list-versions
bindu-studio mesh tree
bindu-studio mesh health
bindu-studio ontology inspect
```

## 2. Query the Ledger Safely (`v_messages`)

Never run `sqlite3` on `~/.bindu/**/runtime/data/*.db`. Use `bindu-studio query` or `POST /api/v1/messages/sql`:

```bash
# Via bindu-studio CLI
bindu-studio query --sql 'SELECT "$id", "$type", "$producer", "$when" FROM v_messages WHERE "$type" = '\''YourType'\'' ORDER BY "$when" DESC LIMIT 20;'
```

Or via `curl` against `POST /api/v1/messages/sql` (request `--auth` credentials from the user if protected and not provided).

## 3. Inspect Errors, Samples & Reactors

```bash
bindu-studio error-event list --limit 20
bindu-studio message-samples export --type <MessageType> --limit 10
bindu-studio plugin list
bindu-studio cel-reactor list
bindu-studio semantic-ai-reactor list
bindu-studio rest-reactor list
```

## 4. Secrets, Access Control & System Config

- **Secrets:** `bindu-studio secrets list` and `bindu-studio secrets set <KEY> --stdin --yes`.
- **Non-interactive user creation:** pass `BINDU_PASSWORD` env var and `--yes` to `bindu-studio access-control add-user`.
- **Time / NTP:** `config.time.ntp_server` is deprecated and ignored by Bindu 1.0.8+; host OS `chrony` / `systemd-timesyncd` manages time sync.
- **Restarting cleanly:** check `bindu-studio config-state` and restart via `bindu-studio reset-bindu` (never `kill -9` unless hung).
