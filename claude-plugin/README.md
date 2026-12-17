# Bindu Sovereign AI Fabric — Claude Code (`claude`) Plugin

Plugin for **Claude Code (Claude CLI)** providing architectural invariants, preflight audit workflows, CLI/debugging runbooks, and safety hooks for **Bindu (Sovereign AI Fabric, 1.0.9+)**.

## Structure

- `.claude-plugin/plugin.json`: Claude Code plugin manifest (`bindu-sovereign-ai-fabric`).
- `CLAUDE.md`: Mandatory invariants (official mechanisms only, *"AI Perceives. Math Acts."*, pure Go stdlib + `bindunet/sdk`, bounded ledger, efficient SQL, Zero-Plaintext Wire Guarantee).
- `skills/bindu-architecture/SKILL.md`: 3-layer architecture, Horn clause contract, reactors, BPR plugins, retention/routing, and local Bindu 1.0.9 docs/SDK pointers.
- `skills/bindu-preflight/SKILL.md`: Pre-deployment dry-run, `go test -race ./...`, `security audit`, `iso audit`, `solution doctor`, and SQL volume/lag checks.
- `skills/bindu-cli-and-debug/SKILL.md`: `bindu-studio` CLI & `POST /api/v1/messages/sql` diagnostics runbook.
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
