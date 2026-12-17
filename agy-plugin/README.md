# Bindu Sovereign AI Fabric — Antigravity (`agy`) Plugin

Plugin for Google Antigravity (`agy`) providing architectural invariants, preflight audit workflows, CLI/debugging runbooks, and safety hooks for **Bindu (Sovereign AI Fabric, 1.0.9+)**.

## Structure

- `plugin.json`: Plugin manifest (`bindu-sovereign-ai-fabric`).
- `rules/AGENTS.md`: Mandatory invariants (official mechanisms only, "AI Perceives. Math Acts.", pure Go stdlib + `bindunet/sdk`, bounded ledger, efficient SQL, Zero-Plaintext Wire Guarantee).
- `skills/bindu-architecture/SKILL.md`: 3-layer architecture, Horn clause contract, reactors, BPR plugins, retention/routing, and local Bindu 1.0.9 docs/SDK pointers.
- `skills/bindu-preflight/SKILL.md`: Pre-deployment dry-run, `go test -race ./...`, `security audit`, `iso audit`, `solution doctor`, and SQL volume/lag checks.
- `skills/bindu-cli-and-debug/SKILL.md`: `bindu-studio` CLI & `POST /api/v1/messages/sql` diagnostics runbook.
- `hooks.json` & `hooks/guard-bindu-db.sh`: `PreToolUse` hook blocking direct `sqlite3` / file access to `~/.bindu/**/runtime/data/*.db`.

## Validate & Install

```bash
agy plugin validate --strict /home/dtorreci/solutions/agy-plugin
agy plugin install /home/dtorreci/solutions/agy-plugin
```
