# Agent-PlugIn — Bindu Sovereign AI Fabric (v1.0.16)

Plugins para asistentes de programación agénticos (**Google Antigravity `agy`**, **Claude CLI `claude`** y **OpenAI Codex CLI `codex`**) orientados a diseñar, validar, depurar y desplegar soluciones MAS, plugins BPR e integraciones MCP sobre **Bindu (Sovereign AI Fabric 1.0.16+)** / compatible desde **1.0.10+**.

## Contenido del repositorio

```text
Agent-PlugIn/
├── agy-plugin/      # Plugin nativo para Google Antigravity (agy) + mcp_config.json
├── claude-plugin/   # Plugin para Claude Code / Claude CLI (claude) + .mcp.json
├── codex-plugin/    # Plugin y skills para OpenAI Codex CLI (codex)
└── README.MD
```

Los tres plugins incluyen:
- **Reglas / invariantes** (`rules/AGENTS.md` en `agy`, `CLAUDE.md` en `claude`, `AGENTS.md` en `codex`): separación en 3 capas (`Semantics -> Runtime -> Operations`), tesis *"AI Perceives. Math Acts."* (cláusulas de Horn `CEL -> AI -> CEL`), Go stdlib + `bindunet/sdk`, retención acotada, consultas SQL eficientes, Zero-Plaintext Wire Guarantee, invariantes de seguridad MCP y prohibición de acceso directo a SQLite.
- **Servidor MCP design-time (`bindu-mcp-plugin --mcp-stdio`)**: incluido de forma nativa en `agy-plugin/mcp_config.json` y `claude-plugin/.mcp.json` (y documentado para `~/.codex/config.toml` en Codex). Expone validadores y auditorías offline de `bindu-studio` (`validate_message_types`, `cel_reactor_validate`, `cel_reactor_dry_run`, `semantic_reactor_dry_run`, `solution_validate`, `run_advisor`, `run_iso_audit`) y el recurso `bindu://docs/BINDU.md` sin necesidad de arrancar `bindu-root`.
- **3 Skills bajo demanda**:
  - `bindu-architecture`: arquitectura de Bindu 1.0.16+ (límite **one-MAS-per-deployment**, `MCPServerSet` singleton en `root` y checklist multi-instancia), reactores CEL/AI/REST (sharding `$producer` y profiling unificado), plugins BPR, servidor MCP (`bindu-mcp-plugin` con `MCPServerSet` y herramientas de observabilidad), clientes web/móvil (`client-sdk/` Node.js y Python) y rutas a la documentación y SDK locales (`~/.bindu/root/releases/1.0.16/`).
  - `bindu-preflight`: gate de validación previa al despliegue (`--dry-run`, `mcp-server validate`, `reactors advise`, `reactors profile`, `system-config execution advise`, validadores MCP/Studio, `go test -race ./...`, `solution doctor`, `security audit`, `iso audit`, revisión de `mcp_server` y diagnóstico SQL).
  - `bindu-cli-and-debug`: runbook operativo con `bindu-studio`, `reactors profile`, `system-config execution advise`, `mcp-server`, `system-config mcp-server` y `POST /api/v1/messages/sql`.
- **Hook `PreToolUse`** (`hooks/guard-bindu-db.sh` en `agy` y `claude`): bloquea comandos que intenten usar `sqlite3` o leer directamente `~/.bindu/**/runtime/data/*.db` / `bindu_messages.db`.

---

## 1. Plugin para Antigravity (`agy-plugin`)

### Validación e instalación

```bash
# Validar estructura y manifiesto
agy plugin validate --strict /home/dtorreci/solutions/Agent-PlugIn/agy-plugin

# Instalar (o actualizar tras cambios)
agy plugin install /home/dtorreci/solutions/Agent-PlugIn/agy-plugin
```

### Gestión desde CLI

```bash
agy plugin list
agy plugin enable bindu-sovereign-ai-fabric
agy plugin disable bindu-sovereign-ai-fabric
agy plugin uninstall bindu-sovereign-ai-fabric
```

### Cómo se usa

Una vez instalado y habilitado:
1. Las **reglas** (`rules/AGENTS.md`) y el **hook** (`hooks.json` sobre `run_command`) se aplican automáticamente en todas tus sesiones de `agy`.
2. El **servidor MCP** (`mcp_config.json`) arranca `bindu-mcp-plugin --mcp-stdio` y expone las herramientas de validación y `bindu://docs/BINDU.md`.
3. Las **skills** se activan automáticamente cuando tu petición trate sobre arquitectura/desarrollo Bindu, MCP, preflight o depuración con `bindu-studio`.

---

## 2. Plugin para Claude CLI (`claude-plugin`)

### Preparación

Asegúrate de que el script del hook tenga permisos de ejecución:

```bash
chmod +x /home/dtorreci/solutions/Agent-PlugIn/claude-plugin/hooks/guard-bindu-db.sh
```

### Instalación permanente (para no usar `--plugin-dir` en cada sesión)

`--plugin-dir` solo carga el plugin durante esa sesión. Para dejarlo instalado de forma permanente en Claude CLI, el repo incluye `.claude-plugin/marketplace.json`:

1. Añade el marketplace local (una sola vez, dentro de `claude` o con `claude plugin`):
   ```text
   /plugin marketplace add /home/dtorreci/solutions/Agent-PlugIn
   /plugin install bindu-sovereign-ai-fabric@bindu-local-plugins
   ```
   *(Elige ámbito **User** para tenerlo activo en todos tus proyectos, o **Local/Project** para un repositorio concreto.)*

### Carga puntual por sesión

```bash
claude --plugin-dir /home/dtorreci/solutions/Agent-PlugIn/claude-plugin
```

### Cómo se usa

1. `CLAUDE.md` aporta las invariantes de Bindu al contexto de la sesión.
2. `.mcp.json` registra el servidor MCP `bindu` (`bindu-mcp-plugin --mcp-stdio`).
3. El hook `PreToolUse` (`hooks/hooks.json`) intercepta la herramienta `Bash` si intenta acceder directamente a `bindu_messages.db` o `~/.bindu/**/runtime/data/*.db`.
4. Las 3 skills en `skills/` quedan disponibles para invocarse automáticamente o por nombre cuando trabajes en un proyecto Bindu.

---

## 3. Plugin para OpenAI Codex CLI (`codex-plugin`)

### Instalación global (recomendada)

Copia las invariantes (`AGENTS.md`) y las 3 skills en las rutas estándar de Codex:

```bash
mkdir -p ~/.codex ~/.agents/skills
cp /home/dtorreci/solutions/Agent-PlugIn/codex-plugin/AGENTS.md ~/.codex/AGENTS.md
cp -r /home/dtorreci/solutions/Agent-PlugIn/codex-plugin/skills/* ~/.agents/skills/
```

Y añade el servidor MCP design-time usando el lanzador portable en `~/.codex/config.toml`:

```toml
[mcp_servers.bindu]
command = "/home/dtorreci/solutions/Agent-PlugIn/codex-plugin/scripts/run-bindu-mcp.sh"
```

> **Si Bindu no está en `$HOME`:** los tres plugins usan `scripts/run-bindu-mcp.sh`, que resuelve `bindu-mcp-plugin` automáticamente en `BINDU_MCP_PLUGIN`, `BINDU_ROOT`, `BINDU_HOME`, `PATH`, directorios vecinos de `bindu-studio`, `BINDU_CONFIG_PATH`, `$HOME/.bindu/root`, `/opt/bindu/root`, `/usr/local/bindu/root`, `/var/lib/bindu/root` y `/srv/bindu/root` (elige la última versión instalada).

### Uso por proyecto o como plugin

- **Por proyecto:** copia `codex-plugin/AGENTS.md` a la raíz de tu proyecto y `codex-plugin/skills/*` a `.codex/skills/` (o `.agents/skills/`).
- **Como plugin:** `codex-plugin/.codex-plugin/plugin.json` empaqueta el nombre, versión (`1.0.16`) y la ruta `./skills/` para su distribución.
