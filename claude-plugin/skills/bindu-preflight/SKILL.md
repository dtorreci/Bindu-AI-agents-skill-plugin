---
name: bindu-preflight
description: >-
  Runs pre-deployment validation and conformance audits for Bindu (Sovereign AI
  Fabric) solutions: isolated --dry-run sandbox, Go -race tests, MCP/A2A config
  and contract checks (mcp-server, a2a-gateway), security audit, iso audit,
  solution doctor, and volume/lag diagnostics via the SQL API.
---

# Bindu Preflight & Audit Gate

Run these steps in order before deploying changes to production or marking a task complete in a Bindu (1.0.19+) solution.

## Step 1 — Offline Validation & Dry-Run

1. If the repository includes a deployment script, run it in simulation mode first:
   ```bash
   ./deploy_mas_solution.sh --dry-run
   ```
2. Validate declarative artifacts with `bindu-studio` (or the equivalent design-time `bindu-mcp-plugin --mcp-stdio` tools: `validate_message_types`, `cel_reactor_validate`, `cel_reactor_dry_run`, `semantic_reactor_dry_run`, `solution_validate`, `run_advisor`, `run_iso_audit`). Treat exit code != 0 as a compilation failure:
   ```bash
   bindu-studio solution validate --file solution.json
   bindu-studio cel-reactor validate --file poc_cel_reactor_config.json
   bindu-studio semantic-ai-reactor dry-run --base-dir .
   ```
   *(Use `--base-dir` with `semantic-ai-reactor dry-run` so encrypted secrets in `accessControlConfig.brs` are preloaded to resolve `secret:<KEY>`.)*

## Step 2 — Go Plugin & Gateway Tests & Hardened Build

For any BPR plugin or Go BFF gateway in the solution, verify pure Go build, race-free tests, and hardened release compilation (stripping symbols, DWARF tables, and local paths):
```bash
go test -race ./...
CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" ./...
```

## Step 3 — Security, ISO, Advisor & Solution Doctor Audits

Run the built-in Bindu conformance, sharding, and health checks:
```bash
bindu-studio solution doctor
bindu-studio reactors advise --solution-file solution.json --smoke-plan --json
bindu-studio system-config execution advise --json
bindu-studio security audit
bindu-studio iso audit --root-url http://127.0.0.1:38080 --auth user:pass --format json   # add --offline for workspace-only static check
```
When live `bindu-root` is reachable, `reactors advise` also checks `$producer` sharding & profiling rules (`CEL_MAILBOX_PRESSURE`, `PRODUCER_SHARD_COLLAPSE`, `PRODUCER_HOTSPOT_SKEW`, `CEL_GATE_DROP_ANOMALY`, `PROFILE_ERROR_RATE_HIGH`). Verify `reactors profile --solution <id> --json` shows healthy mailbox drops/skew.

Verify there are **zero** plaintext secrets in manifests, reactor configs, or wire payloads. If `mcp_server.enabled: true` on `root`, also verify:
- `bindu-studio system-config validate` passes (no deprecated `tools`/`subscriptions` inside `binduConfig.json`).
- Any declarative `MCPServerSet` file passes `bindu-studio mcp-server validate --file <file> --message-types ./poc_message_types.json`.
- `mcp_server.tls.client_ca_file` does **not** reuse internal mesh CA (`runtime/tls/ca.crt`).
- All `mcp_server.auth.clients` public keys reference vault secrets (`secret:<KEY>`).

If `a2a_gateway.enabled: true` on `root` (1.0.17+), also verify:
- `bindu-studio system-config validate` passes (no mixed host/semantic fields).
- Any declarative `A2AGatewaySet` file passes `bindu-studio a2a-gateway validate --file <file> --message-types ./poc_message_types.json` and `push_notifications` is `false` (MVP).
- `a2a_gateway.tls.client_ca_file` does **not** reuse internal mesh CA (`runtime/tls/ca.crt`).
- All `a2a_gateway.auth.clients` public keys reference vault secrets (`secret:<KEY>`) and `AgentCard` stays fail-closed (`a2a:card:read`).

## Step 4 — Volume, Retention & Error Diagnostics (Official SQL API Only)

Never inspect SQLite `.db` files directly. Query `v_messages` via `bindu-studio query` or `POST /api/v1/messages/sql`:
1. Check message volume per `"$type"` against `producers × retentionValue`:
   ```sql
   SELECT "$type", COUNT(*) AS cnt FROM v_messages GROUP BY "$type" ORDER BY cnt DESC LIMIT 50;
   ```
2. Check recent `ErrorEvent` records:
   ```bash
   bindu-studio error-event list --limit 20
   ```
3. Confirm no `context_query` or dashboard panel wraps `"$when"` or `"$arriveTime"` in `datetime(...)` or omits `LIMIT`.
