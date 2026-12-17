---
name: bindu-architecture
description: >-
  Use when designing, explaining, or building a Bindu (Sovereign AI Fabric)
  Multi-Agent System (MAS) solution, message types, CEL/AI/REST reactors, BPR
  Go plugins, dashboards, or web/mobile clients (Bindu 1.0.9+).
---

# Bindu (Sovereign AI Fabric) — Architecture & Authoring Guide

Bindu (version **1.0.9+**) is a deterministic, event-driven Semantic Event Processing Network (SEPN) for industrial and edge Multi-Agent Systems (MAS).

> **Local Reference Docs & SDK (Bindu 1.0.9):**
> - Docs corpus: `~/.bindu/root/releases/1.0.9/public/console/docs/` (start with `BINDU.md`, `llms.txt`, `What Bindu Means to an AI Agent.md`)
> - Go SDK: `~/.bindu/root/releases/1.0.9/sdk/`
> - Web BFF SDK: `~/.bindu/root/releases/1.0.9/public/console/docs/web-client-sdk/` (`BinduClient.js` with `requestReply()` for multi-user isolation)

## 1. The 3-Layer Separation (`Semantics -> Runtime -> Operations`)

1. **Semantics (Declarative Intention):** Message Types (`poc_message_types.json`), schemas, routing/retention policies, dashboards (`poc_dashboards.json`), and MAS bundles (`solution.json` / `.bundle.json`). Semantics never executes code.
2. **Runtime (Enforced Execution):**
   - **CEL Reactors (`CELReactorSet`):** Sub-microsecond in-process Google CEL Horn clause deduction (`P1 && P2 -> Q`).
   - **Semantic AI Reactors (`AISemanticReactorSet`):** Bounded SLM/LLM inference (Ollama, OpenAI, Anthropic `/v1/messages` with `x-api-key` and `tool_use`). Supports `max_tokens`, `temperature`, `reasoning_effort`, `disable_thinking`, `model_options`, and `output_condition` + `error_mapping`.
   - **REST Reactors (`RESTReactorSet`):** Declarative HTTP webhook dispatch using `secret('KEY')` headers.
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
- **SQL Queries (`context_query` & dashboards):**
  - Filter by `"$type" = '...'` (and `"$producer" = ?` when partitioned).
  - Always use a small `LIMIT` (`1–20` reactors, `20–100` dashboards).
  - Sort directly on `"$when" DESC` or `"$arriveTime" DESC`—never wrap them in `datetime(...)`.
  - Never set `history_count` higher than the type's `retentionValue`.
  - Note (`AISemanticReactorSet`): `context_query` snapshots at enqueue time excluding `$when > trigger_when`, `$id`, and `$causation_id`.

## 4. Clients & Secrets

- **Secrets:** Store via `bindu-studio secrets set <KEY> --stdin --yes`; reference via `"secret:KEY"` or `secret('KEY')`.
- **Web BFF:** Use `BinduClient.js` (`requestReply()` isolating by `$correlation_id` / `case_id`), support `--public-readonly`, strict CSP (`script-src 'self'`), and SRI SHA-384 hashes.
- **Mobile/Handheld:** Never embed `bindu-node` on Android/iOS; connect strictly as Leaf Clients over MQTT TLS/mTLS.
