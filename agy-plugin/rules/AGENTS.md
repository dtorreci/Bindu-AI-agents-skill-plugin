# Bindu (Sovereign AI Fabric) — Agent Invariants

These rules apply to any solution or plugin built on **Bindu — Sovereign AI Fabric** (do not confuse with unrelated homonymous projects such as `GetBindu/Bindu`).

## 1. Official Mechanisms Only (No Direct SQLite, Runtime JSONs, or Ad-Hoc MQTT)
- **NEVER** query or mutate `~/.bindu/**/runtime/data/*.db` (including `bindu_messages.db`) directly with `sqlite3` or custom scripts.
- **NEVER** manually edit internal Bindu runtime JSON/config files under `~/.bindu/**/runtime/` (e.g., `mesh.json`, `binduConfig.json`, `accessControlConfig.brs`). Always manage configuration, reactors, message types, and state exclusively through `bindu-studio` (`system-config`, `mesh`, `cel-reactor`, `semantic-ai-reactor`, `rest-reactor`, `dashboard`, `message-types`, `secrets`, `lifecycle`).
- **NEVER** touch, bypass, or open ad-hoc MQTT connections (`paho`, `mosquitto_pub`, raw sockets) on your own—especially inside BPR plugins or agent scripts. BPR plugins communicate strictly via framed JSON over `stdin/stdout` (`bindunet/sdk`); only authorized Leaf Clients over TLS/mTLS (`mobile_and_leaf_client_guide.md`) or `web-client-sdk` (`BinduClient.js`) may connect externally.
- All interactions with Bindu must go exclusively through:
  - Official CLI: `bindu-studio` (`solution doctor`, `ontology inspect`, `plugin list`, `solution list`, `message-samples export`, `query`, `security audit`, `iso audit`, `secrets`, `system-config`).
  - Official HTTP endpoints: `POST /api/v1/messages/sql` (on `v_messages`), `POST /api/v1/maintenance/run`. There is **NO** HTTP `POST /api/v1/publish` endpoint—all message ingress goes through MQTT (`bindu/in` with TLS & auth) or BPR plugins.
  - Official mesh SDK: `bindunet/sdk`, MQTTS/WSS.

## 2. Core Thesis — "AI Perceives. Math Acts."
- Bindu enforces a strict 3-layer separation: **Semantics** (declarative contracts) -> **Runtime** (enforced execution) -> **Operations** (CLI/Console/bundles).
- **Horn Clause Contract ($P_1 \land P_2 \dots \rightarrow Q$):** AI models (SLMs, VLMs, LLMs) are strictly **Ground Term Extractors** or **Bounded Synthesizers**. Never delegate execution authority, safety cutoffs, or business threshold derivations to an AI prompt; enforce them in Google CEL reactors (`CELReactorSet` / `AISemanticReactorSet` `output_condition`).
- Nothing happens unless it is declared. Never assume implicit behavior or invent undocumented fields.

## 3. Pure Go Stdlib + `bindunet/sdk` & Hardened Release Builds
- For BPR plugins and Go gateways, prioritize **pure Go stdlib + `bindunet/sdk`**.
- BPR plugins run as isolated OS processes communicating via framed JSON over `stdin/stdout` (no hidden background HTTP daemons, sockets, or embedded MQTT clients).
- Do not introduce CGO, Python ML runtimes, Node.js build pipelines, or heavy third-party GIS/ML/protobuf dependencies unless explicitly requested by the architect.
- **Code protection & build flags:** Always compile release/distribution Go binaries with `CGO_ENABLED=0 go build -trimpath -ldflags="-s -w"` to strip symbol/DWARF debug tables and local filesystem paths (while still running `go test -race ./...` during verification).

## 4. Bounded Ledger & Outside-Ledger Artifacts
- **High-frequency raw telemetry / ephemeral intermediate events:** keep `persist: false`.
- **Materialized twins / states:** always use `retentionMode: "count"` with a bounded `retentionValue` (never `days` for high-frequency telemetry). Always check the `producers × retentionValue` product.
- **Large payloads** (ML models, meshes, catalogs, tiles, training logs): store under `data/artifacts/`, never inside SQLite.
- **Atomic writes:** any live-updated artifact must use the *temp file + rename* pattern.

## 5. Routing & Efficient SQL Queries
- In `poc_message_types.json`, use `"routing": ["local", "parent"]` or `["local"]` for telemetry; avoid `"child"` without an explicit `$node-dest`.
- In `context_query` (CEL/REST/AI reactors) and `poc_dashboards.json` panels:
  - Always filter by `"$type" = '...'` (and `"$producer" = ?` where applicable).
  - Use a small `LIMIT` (`1–20` in reactors, `20–100` in dashboards) and a time window.
  - **Never** wrap `"$when"` or `"$arriveTime"` in `datetime(...)` inside `WHERE` or `ORDER BY`: sort directly on `"$when" DESC` or `"$arriveTime" DESC` to hit indexes.
  - Ensure `history_count` never exceeds the `retentionValue` of the queried message type.

## 6. Security, Secrets & Mobile/Leaf Clients
- **Zero-Plaintext Wire Guarantee:** Zero secrets (emails, passwords, API keys, webhook tokens) in plain files, MQTT wire payloads, or the browser. Use Bindu's encrypted vault exclusively (`bindu-studio secrets set <KEY> --stdin --yes`) and reference them with `"secret:KEY"` or `secret('KEY')`.
- **Exposed BFF Gateways:** Use `web-client-sdk/` (`BinduClient.js` with `requestReply()`), keep `--public-readonly` mode supported, enforce strict CSP (`script-src 'self'`), and verify SRI SHA-384 hashes on local static assets.
- **Mobile & Leaf Clients:** Never embed or run a `bindu-node` daemon inside Android/iOS. Implement mobile/handheld apps strictly as Leaf Clients over MQTT TLS/mTLS.

## 7. Validation-First Discipline
- Declarative JSON files and BPR plugins are source code. Always run `bindu-studio <component> validate` and `dry-run` with representative payloads before deployment.
