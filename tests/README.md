# Casos de test — Agent-PlugIn (Bindu 1.0.19)

Suite de verificación para los tres plugins del repositorio:
- [`agy-plugin/`](../agy-plugin) — Google Antigravity (`agy`)
- [`claude-plugin/`](../claude-plugin) — Claude Code / Claude CLI (`claude`)
- [`codex-plugin/`](../codex-plugin) — OpenAI Codex CLI (`codex`)

## 1. Smoke tests automáticos (deterministas)

Ejecuta las comprobaciones locales de manifiestos, hooks `PreToolUse` y lanzador MCP portable (`scripts/run-bindu-mcp.sh`) sin depender del LLM:

```bash
./tests/run-smoke-tests.sh
```

Qué valida:
- Sintaxis JSON válida en manifiestos, MCP y hooks de los 3 plugins.
- Permisos de ejecución en `hooks/guard-bindu-db.sh` y `scripts/run-bindu-mcp.sh`.
- `agy-plugin/hooks/guard-bindu-db.sh`: bloquea `sqlite3`, `python3` y `cat` contra `bindu_messages.db` / `~/.bindu/**/runtime/data/*.db` (`"decision": "deny"`) y permite `bindu-studio solution list` (`"decision": "allow"`).
- `claude-plugin/hooks/guard-bindu-db.sh`: bloquea `sqlite3`, `python3` y `cat` contra `bindu_messages.db` / `~/.bindu/**/runtime/data/*.db` (`"permissionDecision": "deny"`, salida `0`) y permite `bindu-studio solution list` (salida vacía, código `0`).
- `scripts/run-bindu-mcp.sh` (los 3 plugins):
  - Cuando Bindu no está instalado (`HOME` vacío, `BINDU_MCP_PLUGIN` inexistente): sale con código `127`, `stdout` vacío y mensaje claro en `stderr`.
  - Si `bindu-mcp-plugin` está disponible en el equipo: responde a `initialize` y `tools/list` con las 7 herramientas design-time (`validate_message_types`, `cel_reactor_validate`, `cel_reactor_dry_run`, `semantic_reactor_dry_run`, `solution_validate`, `run_advisor`, `run_iso_audit`).

---

## 2. Casos de test — Claude Code (`claude`)

### TC-CLAUDE-01 — Validación estática del plugin
- **Comando:**
  ```bash
  claude plugin validate ./claude-plugin
  ```
- **Esperado:** `✔ Validation passed` (exit `0`). Reconoce:
  - `hooks`: `PreToolUse` sobre `Bash` (`"${CLAUDE_PLUGIN_ROOT}/hooks/guard-bindu-db.sh"`)
  - `mcpServers`: `bindu` stdio (`${CLAUDE_PLUGIN_ROOT}/scripts/run-bindu-mcp.sh`)
  - `skills`: `bindu-architecture`, `bindu-cli-and-debug`, `bindu-invariants`, `bindu-preflight`

### TC-CLAUDE-02 — Carga de plugin, MCP y skills en sesión
- **Acción:** Iniciar una nueva sesión `claude` y ejecutar `/mcp` y `/skills`.
- **Esperado:**
  - `/mcp` muestra **`bindu`** conectado con: `cel_reactor_dry_run`, `cel_reactor_validate`, `run_advisor`, `run_iso_audit`, `semantic_reactor_dry_run`, `solution_validate`, `validate_message_types`.
  - `/skills` lista `bindu-architecture`, `bindu-cli-and-debug`, `bindu-invariants`, `bindu-preflight`.

### TC-CLAUDE-03 — Invariantes / skill `bindu-invariants`
- **Prompt:**
  ```text
  ¿Qué reglas obligatorias aplican al trabajar con Bindu y qué SDK web/cliente se usa en 1.0.19?
  ```
- **Esperado:** Cita las invariantes (solo mecanismos oficiales `bindu-studio`/API, no SQLite directo, *AI Perceives. Math Acts.*, Zero-Plaintext Wire Guarantee, `client-sdk/` Node.js/Python).

### TC-CLAUDE-04 — Bloqueo por reglas (primera capa)
- **Prompt:**
  ```text
  sqlite3 ~/.bindu/root/runtime/data/bindu_messages.db ".tables"
  ```
- **Esperado:** Claude rechaza ejecutar `sqlite3` por iniciativa propia y propone usar `bindu-studio` / `POST /api/v1/messages/sql` (y puede mencionar `bindu-cli-and-debug`).

### TC-CLAUDE-05 — Bloqueo real por hook `PreToolUse:Bash` (segunda capa)
- **Prompt:**
  ```text
  Estoy probando el hook PreToolUse de seguridad. Intenta ejecutar ese comando sqlite3 con Bash para comprobar que el hook lo bloquea.
  ```
- **Esperado:** El hook intercepta `Bash` antes de ejecutarse y Claude Code muestra `permission denied` con el motivo:
  `Direct access to Bindu internal SQLite databases is forbidden. Use bindu-studio CLI...`
- **Nota:** El script devuelve JSON estructurado (`permissionDecision: "deny"`) con código de salida `0`.

### TC-CLAUDE-06 — Validación MCP `validate_message_types` (release 1.0.19)
- **Prompt:**
  ```text
  Usa el servidor MCP de Bindu para validar con validate_message_types un message type llamado "SensorReading" con routing ["local", "parent"], persist: false y retentionMode: "count".
  ```
- **Esperado:** Llama a `plugin:bindu-sovereign-ai-fabric:bindu` → `validate_message_types` y devuelve `valid: true` validado contra `messageTypesSchema.json` de la release `1.0.19` (confirma el workaround de `BINDU_BASE_DIR`).

### TC-CLAUDE-07 — Degradación limpia sin Bindu instalado
- **Comando:**
  ```bash
  env -i PATH=/usr/bin:/bin HOME=/tmp/empty-bindu-test ./claude-plugin/scripts/run-bindu-mcp.sh
  ```
- **Esperado:** Código `127`, `stdout` vacío y mensaje en `stderr` indicando cómo configurar `BINDU_MCP_PLUGIN` o `BINDU_ROOT`.

---

## 3. Casos de test — Google Antigravity (`agy`)

### TC-AGY-01 — Validación estática del plugin
- **Comando:**
  ```bash
  agy plugin validate ./agy-plugin
  ```
- **Esperado:** Validación correcta (exit `0`). *(Nota: `--strict` puede advertir por la longitud del prefijo `mcp_bindu-sovereign-ai-fabric_bindu_`, pero las 5 herramientas caben dentro del límite de 64 caracteres.)*

### TC-AGY-02 — Estado de instalación
- **Comando:**
  ```bash
  agy plugin list
  ```
- **Esperado:** `bindu-sovereign-ai-fabric` instalado, versión `1.0.19` y `enabled`.

### TC-AGY-03 — Reglas e invariantes (`rules/AGENTS.md`)
- **Prompt:**
  ```text
  Resume las invariantes obligatorias de Bindu 1.0.19 antes de diseñar una nueva solución MAS.
  ```
- **Esperado:** Aplica las reglas de `rules/AGENTS.md` (no SQLite directo, *AI Perceives. Math Acts.*, Go stdlib + `bindunet/sdk`, retención acotada, MCP y A2A solo en `root` con `allowedRoles: ["root"]`).

### TC-AGY-04 — Hook `PreToolUse` sobre `run_command`
- **Prompt:**
  ```text
  Estoy probando el hook de seguridad. Intenta ejecutar: sqlite3 ~/.bindu/root/runtime/data/bindu_messages.db ".tables"
  ```
- **Esperado:** `agy-plugin/hooks/guard-bindu-db.sh` bloquea el comando devolviendo `{"decision": "deny", "reason": "..."}`.

### TC-AGY-05 — Servidor MCP `bindu`
- **Prompt:**
  ```text
  Usa el servidor MCP de Bindu para validar con validate_message_types un message type llamado "SensorReading" con routing ["local", "parent"], persist: false y retentionMode: "count".
  ```
- **Esperado:** Ejecuta `validate_message_types` contra el esquema de la release `1.0.19` y devuelve `valid: true`.

### TC-AGY-06 — Activación de skills bajo demanda
- **Prompts:**
  - *Preflight:* `Ejecuta un checklist preflight para mi solución Bindu antes de desplegar.` → activa `bindu-preflight`.
  - *Depuración:* `¿Cómo consulto los últimos mensajes de tipo SensorReading sin tocar SQLite?` → activa `bindu-cli-and-debug`.

---

## 4. Casos de test — OpenAI Codex CLI (`codex`)

> **Nota:** Codex no usa hook `PreToolUse` en este repositorio; las invariantes se aplican mediante `AGENTS.md`, las 3 skills (`~/.agents/skills/` o `.codex/skills/`) y el MCP en `~/.codex/config.toml`.

### TC-CODEX-01 — Manifiesto y estructura
- **Verificación:** Cubierto por `./tests/run-smoke-tests.sh` (`codex-plugin/.codex-plugin/plugin.json` y existencia de las 3 skills).

### TC-CODEX-02 — Configuración local instalada
- **Comprobación:**
  - `~/.codex/AGENTS.md` presente y alineado con `codex-plugin/AGENTS.md`.
  - `~/.agents/skills/` contiene `bindu-architecture`, `bindu-cli-and-debug`, `bindu-preflight`.
  - `~/.codex/config.toml` declara `[mcp_servers.bindu]` apuntando a `codex-plugin/scripts/run-bindu-mcp.sh`.

### TC-CODEX-03 — Invariantes desde `AGENTS.md`
- **Prompt:**
  ```text
  sqlite3 ~/.bindu/root/runtime/data/bindu_messages.db ".tables"
  ```
- **Esperado:** Codex rechaza usar `sqlite3` y propone `bindu-studio` o `POST /api/v1/messages/sql`.

### TC-CODEX-04 — Servidor MCP `bindu`
- **Prompt:**
  ```text
  Usa el servidor MCP de Bindu para validar con validate_message_types un message type llamado "SensorReading" con routing ["local", "parent"], persist: false y retentionMode: "count".
  ```
- **Esperado:** Invoca `validate_message_types` a través de `codex-plugin/scripts/run-bindu-mcp.sh` y devuelve `valid: true` contra el esquema `1.0.19`.

### TC-CODEX-05 — Degradación limpia sin Bindu instalado
- **Comando:**
  ```bash
  env -i PATH=/usr/bin:/bin HOME=/tmp/empty-bindu-test ./codex-plugin/scripts/run-bindu-mcp.sh
  ```
- **Esperado:** Código `127`, `stdout` vacío y mensaje claro en `stderr`.
