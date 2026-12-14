---
title: LLM Gateways
type: how-to
tldr: "Route Claude Code through a gateway"
sources:
  - raw/docs/official/gateways.md
  - raw/docs/official/llm-gateway.md
  - raw/docs/official/llm-gateway-connect.md
  - raw/docs/official/llm-gateway-rollout.md
  - raw/docs/official/llm-gateway-protocol.md
  - raw/docs/official/claude-apps-gateway.md
  - raw/docs/official/claude-apps-gateway-deploy.md
  - raw/docs/official/claude-apps-gateway-config.md
  - raw/docs/official/third-party-integrations.md
  - raw/docs/official/amazon-bedrock.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[cloud-providers]]", "[[enterprise-admin]]", "[[settings]]", "[[data-and-privacy]]", "[[open-models]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [llm-gateway, anthropic-base-url, claude-apps-gateway, gateway-setup, api-key-helper]
valid_until: 2027-03-15
---

# LLM Gateways

A gateway is a proxy your organization runs between Claude Code and a model provider. Developers use a gateway-issued credential; the gateway forwards requests to the Anthropic API or a cloud provider ([[cloud-providers]]) with one organization-held credential. That gives you one place for credentials, per-developer usage tracking, budgets and rate limits, audit logging and provider switching. This page covers the official configuration only. Anthropic doesn't endorse third-party gateway products and doesn't support routing Claude Code to non-Claude models; for that, see [[open-models]].

A gateway is not a corporate proxy: `HTTPS_PROXY`/`HTTP_PROXY` cover *all* traffic, gateway variables only model requests. Both can coexist.

## Two options

| | Claude apps gateway | Other LLM gateway |
|---|---|---|
| What it is | Anthropic's self-hosted gateway, built into the `claude` binary | A product your organization runs |
| Developer sign-in | Corporate IdP (OIDC) through `/login`; a browser device flow, so no unattended CI | Static key, bearer token or `apiKeyHelper`, so CI works |
| Compatibility | Ships with each Claude Code release | You keep header and body forwarding current |

## Billing

A gateway credential (`ANTHROPIC_AUTH_TOKEN`, `ANTHROPIC_API_KEY`, an `apiKeyHelper` or a Claude apps gateway sign-in) sets the developer's claude.ai subscription aside: requests bill per token at API rates to the account behind the gateway's provider credential — your Console organization, or your Bedrock, Agent Platform or Foundry account.

With **only** `ANTHROPIC_BASE_URL` and no gateway credential, a saved claude.ai login stays active: requests route through the gateway under subscription limits and billing, and the gateway must forward the OAuth capability in `anthropic-beta` or they fail with `401`.

## Connect a developer machine

If `claude` opens without a login screen, run `/status`: an `Anthropic base URL` line plus an `Auth token` or `API key` line means your admin already configured it.

Otherwise, pick the credential variable that matches how the gateway reads keys:

| Variable | Sent as | Use when |
|---|---|---|
| `ANTHROPIC_AUTH_TOKEN` | `Authorization: Bearer` | "Bearer token", or you weren't told |
| `ANTHROPIC_API_KEY` | `x-api-key` | "API key" or "x-api-key"; needs a one-time approval in interactive mode |
| `apiKeyHelper` setting | Both headers | Key rotates or comes from a vault |

```bash
export ANTHROPIC_BASE_URL=https://llm-gateway.example.com
export ANTHROPIC_AUTH_TOKEN=sk-gateway-key

curl -X POST "$ANTHROPIC_BASE_URL/v1/messages" \
  -H "Authorization: Bearer $ANTHROPIC_AUTH_TOKEN" \
  -H "anthropic-version: 2023-06-01" -H "content-type: application/json" \
  -d '{"model": "claude-sonnet-4-6", "max_tokens": 1, "messages": [{"role": "user", "content": "."}]}'
```

A response starting `{"id":"msg_` works; an unknown-model error still proves the URL and credential good, and a `401` means trying the other variable.

Persist the values, including for background agents, in the `env` block of `~/.claude/settings.json` or `.claude/settings.local.json`, never a committed `.claude/settings.json`; a settings-file `env` value beats a shell export of the same variable ([[settings]]).

**apiKeyHelper:** a command printing only the credential to stdout (`"apiKeyHelper": "~/bin/get-gateway-key.sh"`), cached five minutes; change that with `CLAUDE_CODE_API_KEY_HELPER_TTL_MS`.

**Optional:**

- `ANTHROPIC_CUSTOM_HEADERS`: extra `Name: Value` headers, one per line (`\n` in JSON).
- `customHeadersHelper` setting: a command that adds HTTP headers to model requests, for gateways that need a short-lived token (v2.1.341+). It also works for a proxy in front of a Claude apps gateway, which must then exempt `/device`, `/device/deny`, `/oauth/callback` and the telemetry paths `/v1/metrics`, `/v1/logs`, `/v1/traces`; Claude Desktop sessions connected through `bootstrapUrl` don't send the header. For a credential in `Authorization` or `x-api-key`, use `apiKeyHelper`.
- `CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY=1`: queries the gateway's `GET /v1/models` at startup and adds those names to `/model`. The request times out after 3 seconds (`CLAUDE_CODE_GATEWAY_MODEL_DISCOVERY_TIMEOUT_MS` raises it) and treats any redirect as failure, so serve the endpoint directly at the base URL.
- `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`: for networks that allow egress only to the gateway. It also disables auto-updates and the fast mode availability check. The WebFetch domain check still calls `api.anthropic.com`; turn that off with `skipWebFetchPreflight: true`.
- `CLAUDE_CODE_SKIP_FAST_MODE_NETWORK_ERRORS` or `CLAUDE_CODE_SKIP_FAST_MODE_ORG_CHECK`: restore fast mode, whose check calls `api.anthropic.com` directly.

### Route to a cloud provider through the gateway

Use these only if your gateway team names a provider route. Foundry and Claude Platform on AWS routes use the Anthropic Messages format. A Bedrock or Agent Platform route sends that provider's native format: its model IDs, the `anthropic-beta` subset those providers accept, and fixed thinking budgets instead of adaptive reasoning, effort and context-management fields. `ANTHROPIC_BASE_URL` sends Anthropic IDs and everything the Claude API accepts; a Claude apps gateway sign-in sends Anthropic IDs with the narrower subset. For a model ID Claude Code doesn't recognize, such as a gateway alias, it assumes a 1M context window (since v2.1.323), so declare the real one with `CLAUDE_CODE_MAX_CONTEXT_TOKENS`; a `modelOverrides` entry mapping the real Anthropic ID to the alias supplies that model's capabilities. IDs spelled with a dot, such as `claude-opus-4.8`, resolve to the right model, and `CLAUDE_CODE_MAX_CONTEXT_TOKENS` also sets the window of unrecognized IDs that start with `claude-`, such as `claude-sonnet-latest`. On Bedrock, Vertex, Foundry and Mantle, unrecognized model names such as custom deployment names get the shorter system prompt; `CLAUDE_CODE_SIMPLE_SYSTEM_PROMPT=0` keeps the full one. Automatic model switches after a flagged message also cover such names; `CLAUDE_CODE_DISABLE_REFUSAL_FALLBACK=1` turns them off.

| Provider | Base URL variable | Skip client auth | Gateway token |
|---|---|---|---|
| Bedrock | `ANTHROPIC_BEDROCK_BASE_URL` + `CLAUDE_CODE_USE_BEDROCK=1` | `CLAUDE_CODE_SKIP_BEDROCK_AUTH=1` (leave `AWS_BEARER_TOKEN_BEDROCK` unset) | `ANTHROPIC_AUTH_TOKEN` |
| Bedrock Mantle | `ANTHROPIC_BEDROCK_MANTLE_BASE_URL` + `CLAUDE_CODE_USE_MANTLE=1` | `CLAUDE_CODE_SKIP_MANTLE_AUTH=1` | — |
| Agent Platform | `ANTHROPIC_VERTEX_BASE_URL` + `CLAUDE_CODE_USE_VERTEX=1` (+ `ANTHROPIC_VERTEX_PROJECT_ID`, `CLOUD_ML_REGION`) | `CLAUDE_CODE_SKIP_VERTEX_AUTH=1` | `ANTHROPIC_AUTH_TOKEN` |
| Foundry | `ANTHROPIC_FOUNDRY_BASE_URL` + `CLAUDE_CODE_USE_FOUNDRY=1` | `CLAUDE_CODE_SKIP_FOUNDRY_AUTH=1` (only if the gateway injects `Authorization`) | `ANTHROPIC_FOUNDRY_API_KEY` or `ANTHROPIC_FOUNDRY_AUTH_TOKEN` |
| Claude Platform on AWS | `ANTHROPIC_AWS_BASE_URL` + `CLAUDE_CODE_USE_ANTHROPIC_AWS=1` (+ `ANTHROPIC_AWS_WORKSPACE_ID`) | `CLAUDE_CODE_SKIP_ANTHROPIC_AWS_AUTH=1` | `ANTHROPIC_AUTH_TOKEN` |
| Google Cloud (Anthropic managed) | `ANTHROPIC_GOOGLE_CLOUD_BASE_URL` + `CLAUDE_CODE_USE_ANTHROPIC_GOOGLE_CLOUD=1` (+ `ANTHROPIC_GOOGLE_CLOUD_WORKSPACE_ID` unless the base URL is set) | `CLAUDE_CODE_SKIP_ANTHROPIC_GOOGLE_CLOUD_AUTH=1` | — |

`/status` then shows rows such as `Bedrock base URL` and `AWS auth skipped`.

### Other surfaces

- **VS Code:** set the variables in `claudeCode.environmentVariables` in VS Code user settings (command **Preferences: Open User Settings (JSON)**).
- **Desktop app:** reads its own third-party inference configuration, distributed by an admin or set under Developer → Configure Third-Party Inference. With a gateway, it runs only local sessions.
- **GitHub Actions:** set `ANTHROPIC_BASE_URL` in `env` and pass the key as `anthropic_api_key`. For bearer gateways, also set `ANTHROPIC_AUTH_TOKEN` in `env`.
- **Agent SDK:** in TypeScript, `options.env` replaces the environment, so spread `process.env`. In Python, `env` merges ([[agent-sdk]]).
- Behind a gateway, `/feedback` saves a local archive under `~/.claude/feedback-bundles/` instead of sending, because `ANTHROPIC_AUTH_TOKEN` and non-Anthropic-format keys aren't Anthropic credentials.
- Cloud sessions and Claude Tag aren't part of a gateway deployment; turn them off if traffic must stay on the gateway. Remote Control and voice dictation are unavailable while a gateway credential is active, and Remote Control also while `ANTHROPIC_BASE_URL` points at a non-Anthropic host.

## Roll out a gateway (admins)

The gateway must:

- Accept a supported API format, normally `POST /v1/messages`.
- **Stream** server-sent events as they arrive, including keep-alive pings; Claude Code aborts a stream silent past its idle timeout (300 seconds on gateway connections; [[network-config]]). During long thinking, SSE `ping` events may be the only bytes, so a gateway must not strip or buffer them, and one translating from Bedrock's binary stream should emit its own. Claude Code expects each response's full event sequence through `message_delta` and `message_stop`; a body that ends earlier counts as a dropped connection.
- Route Claude model names such as `claude-sonnet-4-6` upstream.
- Forward `anthropic-beta`, `anthropic-version` and request bodies unchanged, as open lists rather than allowlists.
- Return upstream errors unmodified: Claude Code's automatic recovery matches on error wording.
- Be exempt from request-body WAF inspection, whose XSS rules return `403` on prompts containing source code.

Distribute the base URL and credential through a managed settings file ([[enterprise-admin]]):

```json
{
  "env": { "ANTHROPIC_BASE_URL": "https://llm-gateway.example.com" },
  "apiKeyHelper": "/usr/local/bin/get-gateway-key"
}
```

- To make the gateway the only destination, set `allowedProviders` to `["customEndpoint"]` in the same managed file with the gateway's URL in its `env` block (v2.1.285+); Claude Code then refuses any other destination ([[enterprise-admin]]).
- Dynamic workflows turned off in the admin settings page still run in sessions where `ANTHROPIC_BASE_URL` points at a gateway (`/status` shows the `Organization policy` line as `not fetched with a custom ANTHROPIC_BASE_URL`). In managed settings, set `disableWorkflows` to `true`, or set `allowedProviders` to `["anthropic"]` to refuse gateway and cloud provider sessions (v2.1.285+); with several managed sources, set the key in each.
- Route both an override's alias and the built-in model IDs Claude Code requests, since some background sub-calls request a built-in ID regardless of the override.
- Sessions through a gateway aren't eligible for the HIPAA configuration ([[data-and-privacy]]).
- Don't add `forceLoginMethod` or `forceLoginOrgUUID` alongside a gateway credential: either key blocks `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` and `apiKeyHelper` at startup.
- Size per-key rate limits for client retries: up to 10 attempts with backoff, honoring `Retry-After`.
- Pin developers to a tested release with `requiredMaximumVersion` or `DISABLE_UPDATES`: feature-flag defaults, the starting model, alias resolution and model-capability assumptions are built into each build, so an upgrade can change behavior silently. `ANTHROPIC_DEFAULT_MODEL` and the `ANTHROPIC_DEFAULT_*_MODEL` variables hold the model choice constant.

Verify with a streaming curl request (`data:` lines should arrive incrementally), then check `/status` → `Setting sources`.

### What Claude Code sends

| Header | Use |
|---|---|
| `anthropic-version`, `anthropic-beta` | Forward verbatim |
| `anthropic-workspace-id` | Forward when the upstream is Claude Platform on AWS |
| `x-claude-code-session-id` | Group requests by session |
| `x-claude-code-agent-id`, `x-claude-code-parent-agent-id` | Attribute cost to subagents (identifies an agent, not a person) |
| `x-claude-code-request-class`, `x-claude-code-agent-type`, `x-claude-code-prev-tool-durations`, `x-claude-code-compaction`, `x-claude-code-context-compacted` | Routing and scheduling hints with no prompt text. Sent by default on direct Anthropic API connections; through a custom base URL or cloud provider only with `CLAUDE_CODE_GATEWAY_HINT_HEADERS=1` (`0` turns them off everywhere) |

Claude Code can add `cc_entrypoint` (the client name, such as `cli` or `sdk-ts`; v2.1.346+) and, on some auto mode classifier requests, `fallback_check` to the JSON string in `metadata.user_id`. Forward `metadata.user_id` unchanged and don't reject requests carrying these keys. `CLAUDE_CODE_ATTRIBUTION_HEADER=0` omits `cc_entrypoint` along with the attribution block.

Token-counting endpoints are optional; without them `/context` shows estimates. Forward `cache_control` unchanged, or every turn bills as uncached input. If the upstream rejects beta fields with `400 Extra inputs are not permitted` (common when Anthropic-format requests are forwarded to Bedrock), set `CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS=1` or use the matching provider route. A Bedrock-format gateway must relay `Content-Type: application/vnd.amazon.eventstream` untouched.

On responses, return `retry-after` as integer seconds (a value above 60 stops retries and shows the error), and pass `x-should-retry` and `anthropic-ratelimit-unified-*` through unchanged. If the gateway rejects the advisor tool entry as an unknown tool type (`Input tag 'advisor_20260301'`), Claude Code retries once without it and leaves the advisor out for that base URL until it exits.

**Automatic retries.** When the upstream rejects an optional capability with a `400`, Claude Code re-sends the request once with that part removed or changed and remembers the choice, matching on the error wording, so forward error bodies unmodified. It covers: `thinking.type` `enabled` versus `adaptive`; mid-conversation `role: "system"` messages (sent for Opus 4.8 and later models and unrecognized IDs; text moves to user messages); a `cache_control` marker on those messages; thinking signatures; the advisor tool entry; `output_config.effort` with `effort-2025-11-24` (v2.1.310+); `context_management` (v2.1.304+); tool-search fields such as `defer_loading`; and, for most values, any other `anthropic-beta` value rejected by name (v2.1.314+). Tool search is on by default behind a custom `ANTHROPIC_BASE_URL`. `CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS=1` stops the paired fields; `CLAUDE_CODE_DISABLE_STRUCTURED_OUTPUTS=1` (v2.1.288+) stops only the format. Fine-grained tool streaming is off through a custom base URL unless developers set `CLAUDE_CODE_ENABLE_FINE_GRAINED_TOOL_STREAMING=1`. If a `400` or `422` body isn't recognized and the request carried earlier `thinking` or `redacted_thinking` blocks, Claude Code retries the same body once, then, if that is rejected too, once more without those blocks; a gateway that rewrites error bodies avoids the second retry by putting `capability_rejected: thinking_signature` in the message. `CLAUDE_CODE_DISABLE_REPLAYED_THINKING_PROBE=1` (v2.1.334+) turns both retries off. `x-claude-code-prompt-id` (v2.1.283+) groups requests by user prompt.

An `ANTHROPIC_BASE_URL` gateway receives Anthropic IDs, the full beta set, and adaptive-reasoning and effort fields even for unrecognized alias IDs; provider-format routes and Claude apps gateway sign-ins send only the betas Bedrock and Agent Platform accept.

## Claude apps gateway

Claude apps gateway is built into the `claude` binary and run with `claude gateway --config gateway.yaml`. It suits organizations that must or prefer to route inference through their own cloud provider, for example for data residency. A gateway sign-in replaces a Teams or Enterprise login, and gateway sessions don't fetch claude.ai server-managed settings, so deliver policy from the gateway's `managed` block and leave `forceLoginMethod` and `forceLoginOrgUUID` out of it. `claude gateway --config <file> --check config` validates a config file without starting, and a normal start reports a bad managed policy before it connects to Postgres (v2.1.334+). The 429 for a user's reached spend limit carries `error.details.error_code: spend_limit_reached` (v2.1.333+). `modelPricing` and gateway `pricing.overrides` take `cacheWrite5m` and `cacheWrite1h` (`cache_write_5m`, `cache_write_1h` in `pricing.overrides`) and, for Haiku 5.5, `longPrompt` (`long_prompt`); the old keys still work (v2.1.334+).

**Requirements**

- An OIDC IdP (Okta, Entra ID, Google Workspace, Keycloak, Dex and others; no SAML or LDAP). `oidc.user_id_claim` identifies people by a claim other than `sub`, such as Entra's `oid`, and `token_endpoint_auth_method` supports certificate client authentication (gateway server v2.1.284+).
- PostgreSQL 11 or later (11 to 13 need v2.1.290+ on the server); it holds sign-in state, rate-limit counters and, with spend limits, durable spend, audit and identity tables to back up.
- A native Linux host and Claude Code v2.1.195 or later on server and clients. The Mantle upstream needs v2.1.283+ on the server and the Claude Platform on AWS upstream v2.1.198+.
- HTTPS on a hostname that resolves only to private addresses (RFC 1918, link-local, CGNAT `100.64.0.0/10`, IPv6 ULA, loopback; plain `http://` only for a loopback host). If your internal network uses public IPv4 space you own, list up to four non-overlapping blocks (`/8` to `/32`) in `gatewayInternalNetworks`, read only from a source on the machine (file, plist, HKLM or policy helper); `/login` then accepts a gateway in a listed block only over a direct connection from inside the same block, and an invalid list refuses every new gateway sign-in on that machine. Set the gateway's `access_control.allow_cidrs` to the same blocks, and `listen.trusted_proxies` for a load balancer.
- If `HTTPS_PROXY` or `HTTP_PROXY` applies to the gateway host, sign-in needs a proxy whose hostname resolves to private addresses, or the gateway host in `NO_PROXY` (and `no_proxy`) on developer machines.

**Connect developers** with these keys in the device's managed settings file:

```json
{
  "forceLoginMethod": "gateway",
  "forceLoginGatewayUrl": "https://claude-gateway.internal.example.com",
  "parentSettingsBehavior": "merge"
}
```

Developers press Enter at `/login`, accept the pinned TLS fingerprint and, when the gateway names the account, confirm it; `/status` shows it. Sessions expire within `ttl_hours` (one hour by default) after IdP deprovisioning, and `/logout` ends the session on gateways that advertise revocation. On a machine with no managed settings, developers can put `forceLoginMethod` and `forceLoginGatewayUrl` in `~/.claude/settings.json` (v2.1.295+); project settings are ignored and managed settings switch this off. Deploy the keys to developer machines, not CI runners: on a machine whose managed settings set them, `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` and `apiKeyHelper` sessions exit at startup. `parentSettingsBehavior: "merge"` lets embedding hosts such as Claude Desktop add policy; mirror it into any source that outranks the file and into the policy's `cli` or `code` block. A gateway token identifies the developer who approved sign-in, not the program using it, so don't treat `User-Agent` as proof of origin.

**What the gateway does**

- Enforces model access server-side (`availableModels`, `deniedModels`, `models`; a request naming a blocked model gets a 400 naming the field), delivers per-IdP-group managed settings hourly, relays OTLP/HTTP telemetry (Desktop and Cowork telemetry carries `enduser.sub`) and logs no prompt or completion content.
- Managed-settings enforcement and audit: `managed.require_loaded_settings` refuses requests from people whose Claude Code hasn't loaded the organization's settings (v2.1.340+). Audit events include sign-ins and each request's IP address and user agent. The gateway starts with a warning, not a failure, when a `desktop` setting is one Claude Desktop has removed; four settings, such as `chatTabEnabled`, draw a startup warning because Claude Desktop stops accepting them on December 17, 2026.
- Policies: the first matching policy applies, or with `managed.policy_mode: layered` every matching policy merges over those listed below it (managed MCP servers add up over all matches). A policy's `code` key holds the same settings as `cli` and also applies in Claude Desktop's Code tab; beside `desktop`, it turns on Desktop's gateway mode. `login_notice` shows an operator message on the browser verification page and sign-in screen.
- Spend: per-user limits, plus pooled group budgets (`pooled_budget` on the spend limits admin API, ordered by `admin.pooled_conflict_rule` and `admin.pooled_priority_order`). A cost report at `GET /v1/organizations/analytics/cost` totals past spend per developer, day or IdP group (`admin.identity_retention_days` keeps the daily group record). `/usage` shows today, this week and this month for developers with no limit.
- Upstreams (`bedrock`, `mantle`, Claude Platform on AWS, Claude Models on Google Cloud (`anthropicGoogleCloud`, server v2.1.307+), Agent Platform, Foundry, the Anthropic API) fail over in order and keep no state, so a down upstream is retried on every request that reaches it; `timeouts.upstream_ttfb_ms` shortens the wait. Each upstream takes an optional `models:` list and `groups:` list (v2.1.314+) so a team's developers reach only its AWS account or project. Bedrock, Vertex and Foundry upstreams ignore `ANTHROPIC_*_BASE_URL` variables in the gateway's environment; set `base_url` on the upstream.
- Bedrock guardrails: a `guardrail` block on every `bedrock` upstream (or none; a mix, or a `mantle` upstream beside a guardrail, refuses to boot) applies one guardrail to each request. `input_tagging` adds the input tags the prompt-attacks filter needs (v2.1.316+; once tagged, every filter skips untagged content), and `guardrail_trace` logs which filter fired (v2.1.314+). Client-supplied `amazon-bedrock-*` body fields get a 400.
- Cross-account and cost attribution: `assume_role` on a `bedrock` (v2.1.281+) or `mantle` (v2.1.318+) upstream, with `session_name` set to the developer's email, gives one STS call per developer per hour so AWS bills each developer separately; `aws_bearer_token` upstreams can't use it.
- Operations: `store.postgres_url`, `store.connect_timeout_seconds` (default 5), `store.max_connections` (default 5) and `store.readiness_grace_seconds`. A replica sends at most 256 concurrent upstream requests and queues the rest; add replicas or raise `BUN_CONFIG_MAX_HTTP_REQUESTS`. On `SIGTERM`, in-flight requests get 25 seconds (`CLAUDE_GATEWAY_DRAIN_TIMEOUT_MS`). Sign-in is rate limited per client IP (30 starts and 10 code submissions per 10 minutes). `CLAUDE_GATEWAY_LOG_LEVEL=error` hides the start-up reminder to keep the gateway off the public internet. `CLAUDE_GATEWAY_LOG_FORMAT=json` makes log lines JSON with `severity`, `time` and `message`. `CLAUDE_GATEWAY_PROXY_IS_EGRESS_BOUNDARY=1` hands a forward proxy hostnames instead of resolved IPs. An upstream `headers:` map sends fixed headers to a proxy in front of a provider (`authorization`, `x-api-key`, `host`, `content-type`, `user-agent` and `anthropic-`, `x-goog-`, `x-amz-`, `x-amzn-` names are reserved). Inference responses carry a `request-id` header matching `request_id` in telemetry. Startup warns about upstreams mixing AWS GovCloud with others and about guardrail headers in managed settings that no upstream guardrail backs.

Gateway sessions have no server-side web search, no `/design-sync` or `/import`, and no first-party-only optimizations. The CLI uses the 5-minute cache TTL by default; a policy can request the 1-hour TTL only if every upstream offers it for every served model. The 1M default for Fable and Opus models needs v2.1.287+ on the developer machine.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Startup warning naming two credential sources | Unset the variable, or `/logout` to keep only the gateway credential |
| `401` | Wrong header or variable; see the credential table |
| `API returned an empty or malformed response (HTTP 200)` | The gateway returned HTML or a login page; test with curl |
| `400` naming `thinking`/`adaptive` | Upgrade the upstream model build; on Opus/Sonnet 4.6, `CLAUDE_CODE_DISABLE_ADAPTIVE_THINKING=1` |
| Gateway-worded context-limit `400` | `/compact`, then set `CLAUDE_CODE_AUTO_COMPACT_WINDOW` (minimum 100,000) and `CLAUDE_CODE_MAX_OUTPUT_TOKENS` |
| Login prompt even though curl works | Set `ANTHROPIC_AUTH_TOKEN` in the shell, user settings `env` or managed settings; a project `env` waits for trust |
| `ANTHROPIC_API_KEY` silently ignored | Approve it under `/config` → `Use custom API key` |
