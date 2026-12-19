---
name: bindu-cli-and-debug
description: >-
  Use when inspecting, querying, or troubleshooting a Bindu (1.0.10+) node,
  mesh, plugin, reactor, MCP server, or message flow using bindu-studio and the
  official REST SQL API without touching internal SQLite files.
---

# Bindu CLI & Diagnostics Runbook

Use this workflow to inspect or debug any Bindu 1.0.10+ runtime safely through official mechanisms.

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

- **Secrets:** `bindu-studio secrets list` and `bindu-studio secrets set <KEY> --stdin --yes` (or `bindu-studio access-control secrets set <KEY> --value ... --yes`).
- **Non-interactive user creation:** pass `BINDU_PASSWORD` env var and `--yes` to `bindu-studio access-control add-user`.
- **Time / NTP:** `config.time.ntp_server` is deprecated and ignored by Bindu 1.0.8+; host OS `chrony` / `systemd-timesyncd` manages time sync.
- **Restarting cleanly:** check `bindu-studio config-state` and restart via `bindu-studio reset-bindu` (never `kill -9` unless hung).

## 5. MCP Server (`bindu-mcp-plugin`, 1.0.10+)

`bindu-mcp-plugin` is a **root-only** System BPR plugin (`enabled: false` by default). Configure and inspect it strictly through `bindu-studio`:

```bash
# Inspect effective mcp_server configuration
bindu-studio system-config mcp-server show

# Inspect authorized external MCP clients and exposed tools
bindu-studio system-config mcp-server clients list
bindu-studio system-config mcp-server tools list

# Validate binduConfig.json after any mcp-server change
bindu-studio system-config validate
```

Common `ErrorEvent` codes for MCP triage:
- `MCP_CONFIG_READ_FAILED` / `MCP_CONFIG_INVALID` — check `bindu-studio system-config validate` and `mcp-server show`.
- `MCP_TLS_INIT_FAILED` — verify `mcp_server.tls.*` (never reuse `runtime/tls/ca.crt` as external `client_ca_file`).
- `MCP_LISTEN_FAILED` — port collision or invalid bind address (`--port`).
- `MCP_SERVER_INIT_FAILED` — unresolved `secret:<KEY>` or invalid Ed25519 key in `mcp_server.auth.clients`.
- `MCP_HTTP_SERVE_FAILED` — inspect `bindu-root` logs and restart with `bindu-studio reset-bindu`.

For offline design-time validation without `bindu-root`, invoke the bundled launcher (`scripts/run-bindu-mcp.sh`), which discovers `bindu-mcp-plugin` across `BINDU_MCP_PLUGIN`, `BINDU_ROOT`, `BINDU_HOME`, `PATH`, sibling dirs of `bindu-studio`, `BINDU_CONFIG_PATH`, `$HOME/.bindu/root`, `/opt/bindu/root`, `/usr/local/bindu/root`, `/var/lib/bindu/root`, and `/srv/bindu/root`:
```bash
./scripts/run-bindu-mcp.sh
```
