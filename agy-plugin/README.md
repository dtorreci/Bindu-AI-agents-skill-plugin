# Bindu Sovereign AI Fabric — Antigravity (`agy`) Plugin

Plugin for Google Antigravity (`agy`) providing architectural invariants, preflight audit workflows, CLI/debugging runbooks, design-time MCP integration, A2A gateway guidance, and safety hooks for **Bindu (Sovereign AI Fabric, 1.0.19+)** (compatible from **1.0.10+**).

## Structure

- `plugin.json`: Plugin manifest (`bindu-sovereign-ai-fabric`, v`1.0.19`).
- `mcp_config.json`: Design-time MCP server (`bindu-mcp-plugin --mcp-stdio`) exposing offline `bindu-studio` validators and `bindu://docs/BINDU.md`.
- `rules/AGENTS.md`: Mandatory invariants (official mechanisms only, "AI Perceives. Math Acts.", pure Go stdlib + `bindunet/sdk`, bounded ledger, efficient SQL, Zero-Plaintext Wire Guarantee, MCP and A2A security boundaries).
- `skills/bindu-architecture/SKILL.md`: 3-layer architecture, one-MAS-per-deployment boundary (1.0.16+), Horn clause contract, reactors (sharding `$producer` & unified profiling, 1.0.15+), BPR plugins, MCP server (`bindu-mcp-plugin`, `MCPServerSet` singleton), A2A gateway (`bindu-a2a-plugin`, `A2AGatewaySet`, `a2a-go/v2 v2.9.0`, 1.0.17+), retention/routing, and local Bindu 1.0.19 docs/SDK pointers (`client-sdk/` Node.js + Python).
- `skills/bindu-preflight/SKILL.md`: Pre-deployment dry-run, `mcp-server validate`, `a2a-gateway validate`, MCP/Studio validators, `reactors advise`, `reactors profile`, `system-config execution advise`, `go test -race ./...`, `security audit`, `iso audit`, `solution doctor`, `mcp_server`/`a2a_gateway` checks, and SQL volume/lag checks.
- `skills/bindu-cli-and-debug/SKILL.md`: `bindu-studio` CLI, `reactors profile`, `system-config execution advise`, `mcp-server`, `system-config mcp-server`, `a2a-gateway`, `system-config a2a-gateway`, MCP/A2A error triage, and `POST /api/v1/messages/sql` diagnostics runbook.
- `hooks.json` & `hooks/guard-bindu-db.sh`: `PreToolUse` hook blocking direct `sqlite3` / file access to `~/.bindu/**/runtime/data/*.db`.

## Validate & Install

```bash
agy plugin validate /home/dtorreci/solutions/Agent-PlugIn/agy-plugin
agy plugin install /home/dtorreci/solutions/Agent-PlugIn/agy-plugin
```

*(Note: `agy plugin validate` currently emits 1 non-blocking warning about the MCP tool prefix length `mcp_bindu-sovereign-ai-fabric_bindu_`; passing `--strict` fails on that warning until the plugin/server ID is shortened.)*
