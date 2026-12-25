# Bindu Sovereign AI Fabric — Claude Code (`claude`) Plugin

Plugin for **Claude Code (Claude CLI)** providing architectural invariants, preflight audit workflows, CLI/debugging runbooks, design-time MCP integration, A2A gateway guidance, and safety hooks for **Bindu (Sovereign AI Fabric, 1.0.19+)** (compatible from **1.0.10+**).

## Structure

- `.claude-plugin/plugin.json`: Claude Code plugin manifest (`bindu-sovereign-ai-fabric`, v`1.0.19`).
- `.mcp.json`: Design-time MCP server (`bindu-mcp-plugin --mcp-stdio`) exposing offline `bindu-studio` validators and `bindu://docs/BINDU.md`.
- `skills/bindu-invariants/SKILL.md`: Mandatory invariants (official mechanisms only, *"AI Perceives. Math Acts."*, pure Go stdlib + `bindunet/sdk`, bounded ledger, efficient SQL, Zero-Plaintext Wire Guarantee, MCP and A2A security boundaries).
- `skills/bindu-architecture/SKILL.md`: 3-layer architecture, one-MAS-per-deployment boundary (1.0.16+), Horn clause contract, reactors (sharding `$producer` & unified profiling, 1.0.15+), BPR plugins, MCP server (`bindu-mcp-plugin`, `MCPServerSet` singleton), A2A gateway (`bindu-a2a-plugin`, `A2AGatewaySet`, `a2a-go/v2 v2.9.0`, 1.0.17+), retention/routing, and local Bindu 1.0.19 docs/SDK pointers (`client-sdk/` Node.js + Python).
- `skills/bindu-preflight/SKILL.md`: Pre-deployment dry-run, `mcp-server validate`, `a2a-gateway validate`, MCP/Studio validators, `reactors advise`, `reactors profile`, `system-config execution advise`, `go test -race ./...`, `security audit`, `iso audit`, `solution doctor`, `mcp_server`/`a2a_gateway` checks, and SQL volume/lag checks.
- `skills/bindu-cli-and-debug/SKILL.md`: `bindu-studio` CLI, `reactors profile`, `system-config execution advise`, `mcp-server`, `system-config mcp-server`, `a2a-gateway`, `system-config a2a-gateway`, MCP/A2A error triage, and `POST /api/v1/messages/sql` diagnostics runbook.
- `hooks/hooks.json` & `hooks/guard-bindu-db.sh`: `PreToolUse` hook on `Bash` blocking direct `sqlite3` / file access to `~/.bindu/**/runtime/data/*.db`.

## Instalación permanente en Claude CLI (sin `--plugin-dir`)

El flag `--plugin-dir` solo aplica a la sesión actual. Para que Claude recuerde el plugin siempre, usa el marketplace local incluido en la raíz del repositorio (`../.claude-plugin/marketplace.json`).

Dentro de `claude`:

```text
/plugin marketplace add /home/dtorreci/solutions/Agent-PlugIn
/plugin install bindu-sovereign-ai-fabric@bindu-local-plugins
```

*(Elige ámbito **User** si lo quieres activo en todos tus proyectos.)*

## Carga puntual por sesión

```bash
claude --plugin-dir /home/dtorreci/solutions/Agent-PlugIn/claude-plugin
```
