---
name: bindu-cli-and-debug
description: >-
  Use when inspecting, querying, or troubleshooting a Bindu (1.0.10+) node,
  mesh, plugin, reactor, MCP server, or message flow using bindu-studio and the
  official REST SQL API without touching internal SQLite files.
---

# Bindu CLI & Diagnostics Runbook

Use this workflow to inspect or debug any Bindu 1.0.16+ runtime safely through official mechanisms.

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

## 3. Inspect Errors, Samples, Profiling & Reactors

```bash
bindu-studio error-event list --limit 20
bindu-studio message-samples export --type <MessageType> --limit 10
bindu-studio plugin list
bindu-studio cel-reactor list
bindu-studio semantic-ai-reactor list
bindu-studio rest-reactor list

# Unified reactor profiling & sharding diagnostics (1.0.15+)
bindu-studio reactors profile --solution <solution-id> --json --auth user:pass
bindu-studio cel-reactor profile --solution <solution-id> --json --auth user:pass
bindu-studio semantic-ai-reactor profile --range 24h --include-samples --json --auth user:pass
bindu-studio rest-reactor profile --range 24h --include-samples --json --auth user:pass

# Deterministic reactor & execution engine advisors (1.0.15+)
bindu-studio reactors advise --solution-file ./solution.json --smoke-plan --json
bindu-studio system-config execution advise --json
bindu-studio system-config execution advise --apply --yes
```

## 4. Secrets, Access Control & System Config

- **Secrets:** `bindu-studio secrets list` and `bindu-studio secrets set <KEY> --stdin --yes` (or `bindu-studio access-control secrets set <KEY> --value ... --yes`).
- **Non-interactive user creation:** pass `BINDU_PASSWORD` env var and `--yes` to `bindu-studio access-control add-user`.
- **Time / NTP:** `config.time.ntp_server` is deprecated and ignored by Bindu 1.0.8+; host OS `chrony` / `systemd-timesyncd` manages time sync.
- **Restarting cleanly:** check `bindu-studio config-state` and restart via `bindu-studio reset-bindu` (never `kill -9` unless hung).

## 5. MCP Server (`bindu-mcp-plugin`, 1.0.10+ / 1.0.12 `MCPServerSet` / 1.0.15 Observability)

`bindu-mcp-plugin` is a **root-only** System BPR plugin (`enabled: false` by default). Configure host/TLS/clients via `bindu-studio system-config mcp-server` and semantic resources/tools/subscriptions via `bindu-studio mcp-server` (`MCPServerSet`):

In addition to `query_recent_events`, `list_error_events`, and `explain_correlation`, runtime MCP agents with `mcp:resources:read` can invoke `get_reactor_profile`, `run_doctor_benchmark`, `get_solution_doctor`, `run_advisor`, and `run_iso_audit` (`run_advisor` and `run_iso_audit` also work offline in `--mcp-stdio` mode).

```bash
# Inspect effective mcp_server host/TLS/auth configuration
bindu-studio system-config mcp-server show

# Inspect authorized external MCP clients
bindu-studio system-config mcp-server clients list

# Inspect or validate declarative MCPServerSet (resources, exposed_tools, subscriptions)
bindu-studio mcp-server show --auth user:pass
bindu-studio mcp-server validate --file ./poc_mcp_server.json --message-types ./poc_message_types.json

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
