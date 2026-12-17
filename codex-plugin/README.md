# Bindu Sovereign AI Fabric — OpenAI Codex CLI (`codex`) Plugin

Plugin e instrucciones para **OpenAI Codex CLI** orientados a diseñar, validar y depurar soluciones MAS y plugins BPR sobre **Bindu (Sovereign AI Fabric 1.0.9+)**.

## Structure

- `.codex-plugin/plugin.json`: Manifiesto del plugin para Codex (`bindu-sovereign-ai-fabric`, v`1.0.9`).
- `AGENTS.md`: Invariantes de Bindu (solo mecanismos oficiales sin acceso directo a SQLite, *"AI Perceives. Math Acts."*, Go stdlib + `bindunet/sdk`, retención acotada, SQL eficiente y Zero-Plaintext Wire Guarantee).
- `skills/bindu-architecture/SKILL.md`: Arquitectura de 3 capas, contrato de cláusulas de Horn, reactores, plugins BPR y rutas locales a la documentación/SDK de Bindu 1.0.9.
- `skills/bindu-preflight/SKILL.md`: Validación offline (`--dry-run`), `go test -race ./...`, `solution doctor`, `security audit`, `iso audit` y diagnóstico SQL.
- `skills/bindu-cli-and-debug/SKILL.md`: Runbook de `bindu-studio` y `POST /api/v1/messages/sql`.

## Instalación y uso en Codex CLI

### Opción A — Instalación global (recomendada para todos tus proyectos)

Copia las skills y las invariantes `AGENTS.md` en tu directorio global de Codex/Agentes:

```bash
mkdir -p ~/.codex ~/.agents/skills
cp /home/dtorreci/solutions/Agent-PlugIn/codex-plugin/AGENTS.md ~/.codex/AGENTS.md
cp -r /home/dtorreci/solutions/Agent-PlugIn/codex-plugin/skills/* ~/.agents/skills/
```

### Opción B — Por proyecto o vía plugin

- **Por proyecto:** copia `AGENTS.md` a la raíz de tu repositorio Bindu y las skills a `.codex/skills/` (o `.agents/skills/`).
- **Vía marketplace/plugin:** apunta al directorio `codex-plugin/` (que contiene `.codex-plugin/plugin.json` y `skills/`).
