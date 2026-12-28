---
name: bindu-architecture
description: >-
  Use when designing, explaining, or building a Bindu (Sovereign AI Fabric)
  Multi-Agent System (MAS) solution, message types, CEL/AI/REST reactors, BPR
  Go plugins, MCP server and A2A gateway integrations, dashboards, or web/mobile clients (Bindu 1.0.10+).
---

# Bindu (Sovereign AI Fabric) — Architecture & Authoring Guide

Bindu (version **1.0.21+**) is a deterministic, event-driven Semantic Event Processing Network (SEPN) for industrial and edge Multi-Agent Systems (MAS).

> **Local Reference Docs & SDK (Bindu 1.0.21):**
> - Default root: `${BINDU_ROOT:-~/.bindu/root}` (also check `/opt/bindu/root` or `BINDU_HOME` if not installed under `$HOME`)
> - Docs corpus: `${BINDU_ROOT:-~/.bindu/root}/releases/1.0.21/public/console/docs/` (start with `BINDU.md`, `llms.txt`, `What Bindu Means to an AI Agent.md`, `system_mcp_bpr_user_guide.md`, `system_a2a_bpr_user_guide.md`; remote fallback if no local install: `https://bindu-net.web.app/llms-full.txt`; Endogenous Observability white paper: `https://bindu-net.web.app/endogenous-observability/`)
> - Go SDK: `${BINDU_ROOT:-~/.bindu/root}/releases/1.0.21/sdk/`
> - Leaf Client SDKs (Node.js & Python): `${BINDU_ROOT:-~/.bindu/root}/releases/1.0.21/public/console/docs/client-sdk/` (`BinduClient.js` / `BinduClient` & `AsyncBinduClient` with `requestReply()` / `request_reply()` for multi-user isolation)

## 1. The 3-Layer Separation (`Semantics -> Runtime -> Operations`)

1. **Semantics (Declarative Intention):** Message Types (`poc_message_types.json`), schemas, routing/retention policies, dashboards (`poc_dashboards.json`), and MAS bundles (`solution.json` / `.bundle.json`). Semantics never executes code.
2. **Runtime (Enforced Execution):**
   - **CEL Reactors (`CELReactorSet`):** Sub-microsecond in-process Google CEL Horn clause deduction (`P1 && P2 -> Q`). Runs on per-`$producer` sharded actor workers (default `0=auto`: `GOMAXPROCS` clamped `[2..32]`, minimum `4` on `root`; manual override `1..64` via `bindu-studio system-config execution set --cel-worker-shards <1..64>` or `system-config execution advise`).
   - **Semantic AI Reactors (`AISemanticReactorSet`):** Bounded SLM/LLM inference (Ollama, OpenAI, Anthropic `/v1/messages` with `x-api-key` and `tool_use`). Supports `max_tokens`, `temperature`, `reasoning_effort`, `disable_thinking`, `model_options`, and `output_condition` + `error_mapping`.
   - **REST Reactors (`RESTReactorSet`):** Declarative HTTP webhook dispatch using `secret('KEY')` headers.
   - **Unified Reactor Profiling (1.0.15+):** All three reactor consoles share `GET /console/profile/reactors` (CLI parity: `bindu-studio reactors profile` / `<cel|semantic-ai|rest>-reactor profile`).
   - **BPR Plugins:** External Go processes (pure Go stdlib + `bindunet/sdk`) communicating strictly via framed JSON over `stdin/stdout`.
3. **Operations (Mesh & Vault Fabric):** `mesh.json` topology, OTA desired-state snapshots, AES-256-GCM encrypted secrets vault (`accessControlConfig.brs`), and sovereign SQLite WAL ledger (`v_messages`).

## 2. Core Thesis: "AI Perceives. Math Acts."

- **Horn Clause Contract:** AI models are strictly **Ground Term Extractors** or **Bounded Synthesizers**. They never hold execution authority, safety cutoffs, or threshold derivations.
- **Deterministic Sandwich (`CEL -> AI -> CEL`):**
  1. **Inbound CEL Gate (`trigger_condition`):** Short-circuits routine telemetry at zero token cost.
  2. **Schema-Constrained Inference:** AI outputs structured JSON; failures emit typed `ErrorEvent`s (`LLM_QUOTA_EXCEEDED`, `LLM_RATE_LIMITED`, `LLM_AUTH_FAILED`, `LLM_OUTPUT_TRUNCATED`).
  3. **Outbound CEL Gate (`output_condition` / downstream `CELReactorSet`):** Validates invariants before `ctx.Emit`.

## 3. Ingress, State, Routing & Retention Rules

- **Ingress:** All telemetry enters via MQTT (`bindu/in` over TLS/mTLS) or BPR plugins. There is **no** `POST /api/v1/publish` HTTP endpoint.
- **Retention:**
  - Ephemeral/high-frequency raw signals: `persist: false`.
  - Materialized twins/states: `retentionMode: "count"` with bounded `retentionValue` (check `producers × retentionValue`).
  - Large artifacts (models, tiles, logs): store under `data/artifacts/` using atomic temp-file + rename, never in SQLite.
- **Routing:** Use `["local", "parent"]` or `["local"]` for telemetry; avoid `"child"` without explicit `$node-dest`.
- **Delivery Policy (1.0.21+):** Optional `delivery_policy` (`"drop" | "reject" | "spool"`) on Message Types controls backpressure when a consuming plugin mailbox is full (defaults to `"drop"` for ephemeral types and `"spool"` for persistent types).
- **SQL Queries (`context_query` & dashboards):**
  - Filter by `"$type" = '...'` (and `"$producer" = ?` when partitioned).
  - Always use a small `LIMIT` (`1–20` reactors, `20–100` dashboards).
  - Sort directly on `"$when" DESC` or `"$arriveTime" DESC`—never wrap them in `datetime(...)`.
  - Never set `history_count` higher than the type's `retentionValue`.
  - Note (`AISemanticReactorSet`): `context_query` snapshots at enqueue time excluding `$when > trigger_when`, `$id`, and `$causation_id`.

## 4. Clients & Secrets

- **Secrets:** Store via `bindu-studio secrets set <KEY> --stdin --yes`; reference via `"secret:KEY"` or `secret('KEY')`.
- **Web BFF / Backend Services:** Use `client-sdk/` (zero-dependency Node.js `BinduClient.js` or Python `BinduClient` / `AsyncBinduClient` with `requestReply()` / `request_reply()` isolating by `$correlation_id` / `case_id`), support `--public-readonly`, strict CSP (`script-src 'self'`), and SRI SHA-384 hashes.
- **Mobile/Handheld:** Never embed `bindu-node` on Android/iOS; connect strictly as Leaf Clients over MQTT TLS/mTLS.

## 5. MCP Server (`bindu-mcp-plugin`, Bindu 1.0.10+ / 1.0.12 `MCPServerSet` / 1.0.15 Observability)

- **Root-Only System BPR Plugin (`allowedRoles: ["root"]`):** Conditionally spawned by `bindu-root` when `mcp_server.enabled: true` in `binduConfig.json` (disabled by default; never runs on `bindu-node`).
- **Host vs. Semantic Split (1.0.12+):** `binduConfig.json` (`bindu-studio system-config mcp-server`) holds host/network/TLS/client-key settings only; semantic contracts (`resources`, `tools`, `subscriptions`) are managed declaratively as `MCPServerSet` artifacts via `bindu-studio mcp-server` (hot-reloads `bindu-mcp-plugin` without restarting `bindu-root`).
- **Dual Mode:**
  - **Runtime (Streamable HTTP + HTTPS + EdDSA JWT):** Exposes bounded `v_messages` Resources (`LIMIT <= 100`, wrapped in `untrusted_physical_data` against indirect prompt injection), read-only query tools (`query_recent_events`, `list_error_events`, `explain_correlation`), **1.0.15+ observability/audit tools** (`get_reactor_profile`, `run_doctor_benchmark`, `get_solution_doctor`, `run_advisor`, `run_iso_audit` — enriched with `/api/v1/debug/execution` when `BINDU_ROOT_URL` / `BINDU_QUERY_API_URL` and auth are configured), and CEL-guarded proposal tools (`MCPIntentProposal` -> `CELReactor` -> `MCPActionVerdict` [`accepted | clamped | rejected`] or `ErrorEvent` with `$correlation_id` & `idempotency_key` deduplication).
  - **Design-Time (`--mcp-stdio`):** Exposes offline `bindu-studio` validators & audits (`validate_message_types`, `cel_reactor_validate`, `cel_reactor_dry_run`, `semantic_reactor_dry_run`, `solution_validate`, `run_advisor`, `run_iso_audit`) and `bindu://docs/BINDU.md` to AI coding assistants without starting `bindu-root`.
- **Security Boundary:** Never accesses SQLite directly (uses `ctx.QueryReadOnly`); never reuses internal mesh CA (`runtime/tls/ca.crt`) as external `tls.client_ca_file`; opt-in `subscriptions` (`MCPResourceSignal`) consume only terminal post-CEL `MessageType` signals.
- **Single-MAS Production Boundary & Singleton MCP (1.0.16+):** `bindu-root` and `bindu-mcp-plugin` follow a **one-MAS-per-deployment** production model. `MCPServerSet` is a **root-only singleton** (`routing: ["local"]`, `retentionMode: "count"`, `retentionValue: 1`), not a multi-tenant registry. Running multiple MAS solutions on one `bindu-root` is only for dev/prototyping in trusted environments (generic read queries over `v_messages` remain shared). In production, isolate distinct security/compliance boundaries in separate `bindu-root` instances (distinct `--prefix`, `--service-name`, `backup.destinationDir`, `bindu_server.producer_id`, CA trust, and non-overlapping ports across `binduConfig.json` [`console`, `console_ws`, `studio`, `mcp_server`, `a2a_gateway`] and `mesh.json` [`rest_query`, `mesh_mqtt`, `mqtt_integration`, `ws_integration`]). Cross-MAS collaboration is implemented via the **Agent2Agent (`bindu-a2a-plugin`) gateway** (1.0.21+).
- **Reference Tutorial:** `${BINDU_ROOT:-~/.bindu/root}/releases/1.0.21/public/console/docs/mcp-server/tutorial-guide.md` (includes `simulate_mcp_agent.go` for Ollama/mock hosts).

## 6. A2A Gateway (`bindu-a2a-plugin`, Bindu 1.0.21+)

- **Complementary Protocol Boundary:**
  - **MCP (`bindu-mcp-plugin`):** Vertical **Agent <-> Tools/Context** (`MCPServerSet`, `MCPIntentProposal`, `MCPActionVerdict`, `MCPResourceSignal`).
  - **A2A (`bindu-a2a-plugin`):** Horizontal **Agent <-> Agent** across peer MAS clusters/orchestrators such as Google ADK or LangGraph (`A2AGatewaySet`, `A2ATaskRequest`, `A2ATaskVerdict`, `A2ATaskSignal`).
- **Root-Only System BPR Plugin (`allowedRoles: ["root"]`):** Conditionally spawned by `bindu-root` when `a2a_gateway.enabled: true` in `binduConfig.json` (disabled by default; excluded/pruned on `bindu-node`).
- **Protocol & Runtime (`a2a-go/v2 v2.9.0`, `A2A-Version: 1.0`):**
  - Dual bindings on one authenticated TLS listener: `JSONRPC` (default `endpoint_path: "/a2a"`) and `HTTP+JSON` REST (default `rest_base_path: "/a2a/v1"`).
  - **Fail-Closed `AgentCard`** (`GET /.well-known/agent-card.json` & `/.well-known/agent.json`): requires auth + `a2a:card:read` scope in every `auth.mode` except `none_local_only`.
  - **Task Lifecycle & SSE Streaming:** `message/send`, `tasks/get`, `tasks/cancel`, `message/stream`, `tasks/subscribe` (`submitted -> working -> input-required | completed | rejected | failed | canceled`; `clamped` maps to `completed` with `"verdict": "clamped"`). Bounded SSE concurrency with selective `WriteTimeout: 120s` clearing.
  - **Isolated TaskStore & MVP Bounds:** State, history, and `(caller_id, idempotency_key)` deduplication live in `runtime/data/a2a_gateway_tasks.db` (never opens Bindu's core DB). `FilePart` supports `inline_small_only`; push notification webhooks are strictly disabled (`push_notifications: false`).
- **Host vs. Semantic Split:**
  - **Host (`binduConfig.json` via `bindu-studio system-config a2a-gateway`):** `enabled`, `bind`, `port` (`8447`), `endpoint_path`, `rest_base_path`, `public_url`, `tls` (never reuse `runtime/tls/ca.crt`), `allowed_origins`, `auth` (`eddsa_jwt` / `mtls_or_signed` / `none_local_only`, `clients[]` referencing vault secrets), `execution`.
  - **Semantic Contract (singleton `A2AGatewaySet` via `bindu-studio a2a-gateway` or `#a2a-gateway`):** `agent_card`, `skills[]`, `artifacts` (`max_payload_bytes`, `include_lineage_meta`, `untrusted_wrapper`, `media_mode`), and post-CEL `subscriptions` (live hot-reload without restarting `bindu-root`).
- **Reference Docs & Tutorial:** `${BINDU_ROOT:-~/.bindu/root}/releases/1.0.21/public/console/docs/system_a2a_bpr_user_guide.md` and `a2a-gateway/tutorial-guide.md` (includes `simulate_a2a_client.sh`).
