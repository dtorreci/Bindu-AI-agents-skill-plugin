# Bindu Sovereign AI Fabric — Antigravity (`agy`) Plugin

Plugin for Google Antigravity (`agy`) providing architectural invariants, preflight audit workflows, CLI/debugging runbooks, design-time MCP integration, and safety hooks for **Bindu (Sovereign AI Fabric, 1.0.10+)**.

## Structure

- `plugin.json`: Plugin manifest (`bindu-sovereign-ai-fabric`, v`1.0.10`).
- `mcp_config.json`: Design-time MCP server (`bindu-mcp-plugin --mcp-stdio`) exposing offline `bindu-studio` validators and `bindu://docs/BINDU.md`.
- `rules/AGENTS.md`: Mandatory invariants (official mechanisms only, "AI Perceives. Math Acts.", pure Go stdlib + `bindunet/sdk`, bounded ledger, efficient SQL, Zero-Plaintext Wire Guarantee, MCP security boundaries).
- `skills/bindu-architecture/SKILL.md`: 3-layer architecture, Horn clause contract, reactors, BPR plugins, MCP server (`bindu-mcp-plugin`), retention/routing, and local Bindu 1.0.10 docs/SDK pointers (`client-sdk/` Node.js + Python).
- `skills/bindu-preflight/SKILL.md`: Pre-deployment dry-run, MCP/Studio validators, `go test -race ./...`, `security audit`, `iso audit`, `solution doctor`, and SQL volume/lag checks.
- `skills/bindu-cli-and-debug/SKILL.md`: `bindu-studio` CLI, `system-config mcp-server`, MCP error triage, and `POST /api/v1/messages/sql` diagnostics runbook.
- `hooks.json` & `hooks/guard-bindu-db.sh`: `PreToolUse` hook blocking direct `sqlite3` / file access to `~/.bindu/**/runtime/data/*.db`.

## Validate & Install

```bash
agy plugin validate --strict /home/dtorreci/solutions/Agent-PlugIn/agy-plugin
agy plugin install /home/dtorreci/solutions/Agent-PlugIn/agy-plugin
```
