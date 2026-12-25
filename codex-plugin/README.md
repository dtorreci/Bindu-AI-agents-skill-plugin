# Bindu Sovereign AI Fabric — OpenAI Codex CLI (`codex`) Plugin

Plugin e instrucciones para **OpenAI Codex CLI** orientados a diseñar, validar y depurar soluciones MAS, plugins BPR e integraciones **MCP** / **A2A** sobre **Bindu (Sovereign AI Fabric 1.0.19+)** / compatible desde **1.0.10+**.

## Structure

- `.codex-plugin/plugin.json`: Manifiesto del plugin para Codex (`bindu-sovereign-ai-fabric`, v`1.0.19`).
- `AGENTS.md`: Invariantes de Bindu (solo mecanismos oficiales sin acceso directo a SQLite, *"AI Perceives. Math Acts."*, Go stdlib + `bindunet/sdk`, retención acotada, SQL eficiente, Zero-Plaintext Wire Guarantee e invariantes MCP/A2A).
- `skills/bindu-architecture/SKILL.md`: Arquitectura de 3 capas, límite one-MAS-per-deployment y checklist multi-instancia (1.0.16+), contrato de cláusulas de Horn, reactores (sharding `$producer` y profiling unificado en 1.0.15+), plugins BPR, servidor MCP (`bindu-mcp-plugin`, `MCPServerSet` singleton), gateway A2A (`bindu-a2a-plugin`, `A2AGatewaySet`, `a2a-go/v2 v2.9.0`, nuevo en 1.0.17) y rutas locales a la documentación/SDK de Bindu 1.0.19 (`client-sdk/` Node.js + Python).
- `skills/bindu-preflight/SKILL.md`: Validación offline (`--dry-run`, `mcp-server validate`, `a2a-gateway validate`, validadores MCP/Studio), `reactors advise`, `reactors profile`, `system-config execution advise`, `go test -race ./...`, `solution doctor`, `security audit`, `iso audit`, chequeos `mcp_server` / `a2a_gateway` y diagnóstico SQL.
- `skills/bindu-cli-and-debug/SKILL.md`: Runbook de `bindu-studio`, `reactors profile`, `system-config execution advise`, `mcp-server`, `system-config mcp-server`, `a2a-gateway`, `system-config a2a-gateway`, triage MCP/A2A y `POST /api/v1/messages/sql`.

## Instalación y uso en Codex CLI

### Opción A — Instalación global (recomendada para todos tus proyectos)

Copia las skills y las invariantes `AGENTS.md` en tu directorio global de Codex/Agentes:

```bash
mkdir -p ~/.codex ~/.agents/skills
cp /home/dtorreci/solutions/Agent-PlugIn/codex-plugin/AGENTS.md ~/.codex/AGENTS.md
cp -r /home/dtorreci/solutions/Agent-PlugIn/codex-plugin/skills/* ~/.agents/skills/
```

Y añade el servidor MCP design-time (`bindu-mcp-plugin --mcp-stdio`) usando el lanzador portable `scripts/run-bindu-mcp.sh` en `~/.codex/config.toml`:

```toml
[mcp_servers.bindu]
command = "/home/dtorreci/solutions/Agent-PlugIn/codex-plugin/scripts/run-bindu-mcp.sh"
```

*(El lanzador busca `bindu-mcp-plugin` en `BINDU_MCP_PLUGIN`, `BINDU_ROOT`, `BINDU_HOME`, `PATH`, directorios vecinos de `bindu-studio`, `BINDU_CONFIG_PATH`, `$HOME/.bindu/root`, `/opt/bindu/root`, `/usr/local/bindu/root`, `/var/lib/bindu/root` y `/srv/bindu/root`, eligiendo la versión más reciente.)*

### Opción B — Por proyecto o vía plugin

- **Por proyecto:** copia `AGENTS.md` a la raíz de tu repositorio Bindu y las skills a `.codex/skills/` (o `.agents/skills/`).
- **Vía marketplace/plugin:** apunta al directorio `codex-plugin/` (que contiene `.codex-plugin/plugin.json` y `skills/`).
