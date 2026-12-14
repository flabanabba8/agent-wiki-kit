---
title: MCP in Claude Code
type: reference
tldr: "Connect external tools through MCP servers"
sources:
  - raw/docs/official/mcp.md
  - raw/docs/official/mcp-quickstart.md
  - raw/docs/official/managed-mcp.md
  - raw/docs/official/features-overview.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/agentic-2026-11/mcp-spec-2026-07-28-changelog.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[plugins]]", "[[enterprise-admin]]", "[[channels]]", "[[advanced-tool-use]]", "[[hooks]]", "[[agent-standards]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [mcp-servers, mcp-json, claude-mcp-add, managed-mcp, mcp-tool-search]
---

# MCP in Claude Code

The Model Context Protocol (MCP) is an open standard for connecting AI tools to external systems ([[agent-standards]]). An MCP server gives Claude Code tools, resources and prompts for an issue tracker, database, browser or API. Connect a server when you keep copying data into chat from another tool. MCP provides the connection; a skill can teach Claude how to use it well. Connect only servers you trust; servers that fetch external content expose you to prompt injection.

## Transports and adding servers

Run these in your shell, not inside a session.

```bash
# Remote HTTP (recommended); SSE-only servers are detected and connected over SSE
claude mcp add --transport http notion https://mcp.notion.com/mcp
claude mcp add --transport http secure-api https://api.example.com/mcp --header "Authorization: Bearer your-token"

# Explicit SSE (deprecated transport)
claude mcp add --transport sse asana https://mcp.asana.com/sse

# Local stdio: everything after -- is the server command
claude mcp add --env AIRTABLE_API_KEY=YOUR_KEY --transport stdio airtable -- npx -y airtable-mcp-server

# WebSocket or any JSON entry
claude mcp add-json events-server '{"type":"ws","url":"wss://mcp.example.com/socket","headers":{"Authorization":"Bearer YOUR_TOKEN"}}'
```

- `--transport` accepts `http`, `sse` and `stdio`, not `ws`. In JSON, `streamable-http` is an alias for `http`. An entry with a `url` but no `type` is read as stdio and skipped.
- Claude Code picks an MCP runtime at launch and keeps it. It uses v2 everywhere, including Amazon Bedrock, Claude Platform on AWS, Google Cloud's Agent Platform, Microsoft Foundry, gateway sign-ins and telemetry-disabled sessions. v2 asks HTTP servers whether they support MCP 2026-07-28 and uses it with those that do, plus claude.ai connector servers in sessions that fetch feature flags; `MCP_PROTOCOL_NEGOTIATION=auto` also asks stdio servers and connectors everywhere, and `legacy` stops it asking. `MCP_SDK_GENERATION=v1` runs the v2 client in a compatibility mode (earlier handshake, relaxed OAuth sign-in checks), because the v1 client is removed. A stdio server that dies in under 3 seconds for its own reason is pinned to the legacy handshake for 7 days.
- `"type": "sdk"` entries in `.mcp.json`, settings, plugins and agent files are skipped with a warning, because only an SDK host application can register an in-process server ([[agent-sdk-control]]).
- Short flags: `-t`, `-H`, `-e`, `-s`. Put another option between `--env` and the server name.
- Stdio servers receive `CLAUDE_PROJECT_DIR` in their environment.
- Server names may contain only letters, numbers, hyphens and underscores. Built-in names such as `workspace`, `claude-in-chrome` and `computer-use` are reserved.
- For setup instructions written for another client, turn a URL into `--transport http`, a launch command into `-- <command>`, or the object inside an `mcpServers` block into `claude mcp add-json <name> '<json>'`.
- To pipe JSON in, run `cat server.json | claude mcp add-json <name> -` outside a session (v2.1.327+).
- `claude mcp add-from-claude-desktop` imports Claude Desktop servers on macOS and WSL. `claude mcp serve` runs Claude Code itself as a stdio MCP server.
- `claude mcp add --web <name> <https-url>` adds a remote server as a claude.ai connector on your account instead of in your Claude Code configuration (v2.1.330+ on Pro, Max and Ultra; v2.1.332+ on Team and Enterprise). It needs a claude.ai login and feature-flag fetching, waits up to 10 minutes for you to finish on claude.ai, and then `/reload-plugins` loads the tools. `claude mcp remove` can't remove a connector.

## Scopes and `.mcp.json`

| Scope | Loads in | Shared | Stored in |
| :-- | :-- | :-- | :-- |
| `local` (default) | Current project | No | `~/.claude.json`, under the project path |
| `project` | Current project | Yes, via git | `.mcp.json` at the project root |
| `user` | All your projects | No | `~/.claude.json`, top-level `mcpServers` |

```json
{
  "mcpServers": {
    "api-server": {
      "type": "http",
      "url": "${API_BASE_URL:-https://api.example.com}/mcp",
      "headers": { "Authorization": "Bearer ${API_KEY}" }
    },
    "playwright": { "type": "stdio", "command": "npx", "args": ["-y", "@playwright/mcp@latest"] }
  }
}
```

- `${VAR}` and `${VAR:-default}` expand in `command`, `args`, `env`, `url` and `headers`. An unset variable with no default stays literal, with a warning. For local, project and user servers, `/mcp` details and `claude mcp list|get` print the reference by name rather than its value; a `managedMcpServers` entry shows only the URL's host.
- In a remote server's `url` and `headers`, credential variables such as `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` and `AWS_BEARER_TOKEN_BEDROCK` always read as empty. Copy the value into a variable with your own name.
- When a name is defined in several places, one whole entry wins, with no field merging. The order is local, project, user, plugin servers, then claude.ai connectors (in `claude -p`, Agent SDK and VS Code sessions, connectors rank above plugin servers). Plugins and connectors are matched by endpoint. An organization's `managedMcpServers` entry outranks all of them.
- Claude Code reads `.mcp.json` at session start; restart after editing. It never reads paths such as `~/.claude/mcp.json`.

## Manage servers

- `claude mcp list`, `claude mcp get <name>` and `claude mcp remove <name> --scope <scope>` manage servers from the shell; `/mcp` manages them in a session. Removing a remote server deletes its stored OAuth tokens.
- Statuses: `✔ Connected`, `! Needs authentication`, `✘ Failed to connect` (with the HTTP status or error detail), `⏸ Pending approval`, `⊘ Disabled for this project`. `/mcp`, `claude mcp list` and `claude mcp get` show `${VAR}` references by name, not their values. A remote server used before can show `cached`, meaning its tool list came from the discovery cache (`MCP_DISCOVERY_CACHE`) and it connects on first use.
- `/mcp enable` and `/mcp disable` with no server name open the MCP screen in the terminal; `all` changes every server (v2.1.335+).
- Toggling a server off in `/mcp` writes `disabledMcpServers` for that project in `~/.claude.json`. Default-off built-ins such as `computer-use` are enabled through `enabledMcpServers`.
- Claude Code refreshes tools on `list_changed` notifications and reconnects dropped remote servers with exponential backoff, up to five attempts. Stdio servers are not reconnected. After five failed attempts the server is marked failed; reconnect it from `/mcp`. If `/mcp` shows it as `retrying`, Claude Code keeps retrying in the background for up to about a day; disable the server for the project to stop it. In `claude -p` and Agent SDK runs, background retries of an HTTP or SSE server after a transient error last about half an hour, or about a day for some servers. The startup notice for servers needing sign-in names each server once and skips it at later launches until it has connected and needs signing in again; `/mcp` always lists them all.

## Approval and trust

Interactive sessions ask before using project-scoped servers from `.mcp.json`, and an approval matches the server's exact name (another spelling asks again); reset choices with `claude mcp reset-project-choices`. `claude -p`, Agent SDK and cloud sessions load them without asking, a cloud session reading the committed `.mcp.json` when the session has one repository. To keep one out, add it to `disabledMcpjsonServers`, exclude project settings with `--setting-sources`, or pass `--strict-mcp-config` so only `--mcp-config` servers load — that flag asks to replace a managed set, so it exits at startup where a `managed-mcp.json` is deployed.

An `enableAllProjectMcpServers` or `enabledMcpjsonServers` approval committed in the repository's `.claude/settings.json` is ignored until you trust the workspace; approvals in user, managed and `--settings` settings still apply. A `headersHelper` from `.mcp.json` or local scope runs only after you trust that project folder. See [[permissions-and-modes]].

## Authentication

- **OAuth:** add the server, then authenticate from `/mcp` or with `claude mcp login <name>`. Pass `--no-browser` over SSH to paste the redirect URL, and use `claude mcp logout <name>` to clear credentials. Tokens are stored securely and refreshed; a 401 triggers one refresh and retry.
- **Pre-registered apps:** `--client-id`, `--client-secret` (masked prompt, or `MCP_CLIENT_SECRET` in CI) and `--callback-port 8080` (MCP sign-in picks its local port itself; set this when your provider accepts only one port), matching a redirect URI of `http://localhost:8080/callback`. In JSON, use the `oauth` object with `clientId`, `callbackPort`, `authServerMetadataUrl` (must be `https://`) and `scopes`, a space-separated list that pins the requested scopes. A tool call that fails with `needs additional permissions` (403 `insufficient_scope`) needs that scope added to `scopes` before you re-authenticate, because Claude Code requests only the pinned set.
- The tool Claude uses to finish an MCP sign-in asks you to confirm even in bypass and auto modes; where nobody can be asked, such as `dontAsk` mode, use `/mcp`. A server that also works signed out is used signed out when its stored sign-in stops working.
- **Static tokens:** `--header "Authorization: Bearer <token>"`. A rejected configured header is reported as a failed connection, not a sign-in prompt.
- **Dynamic headers:** `"headersHelper": "/opt/bin/get-mcp-auth-headers.sh"` must print a JSON object of string headers within 10 seconds. It runs on every connection and receives `CLAUDE_CODE_MCP_SERVER_NAME` and `CLAUDE_CODE_MCP_SERVER_URL`. Helpers from repositories or plugins run without credential-like environment variables.

## Tool search and context

Tool search is on by default: only tool names and server instructions load at start, and Claude discovers full schemas on demand, so adding servers barely affects context. Tool descriptions and server instructions are truncated at 4,096 characters each up front, and at 16,384 when tool search loads a tool's description; `CLAUDE_CODE_MAX_MCP_DESCRIPTION_LENGTH` changes the cap for every server in the session. Tool search is off when `ANTHROPIC_BASE_URL` points at a non-first-party host, and it requires Claude Sonnet 4.5, Haiku 4.5, Opus 4.5 or later. It is unavailable on Microsoft Foundry deployments hosted on Azure.

| `ENABLE_TOOL_SEARCH` | Behavior |
| :-- | :-- |
| unset | Defer all MCP tools, with the fallbacks above |
| `true` | Defer, and send the beta header through proxies |
| `auto` / `auto:N` | Load upfront until definitions reach 10% (or N%) of the context window, then defer |
| `false` | Load all tools upfront |

Set `"alwaysLoad": true` on a server, or `"anthropic/alwaysLoad": true` in a tool's `_meta`, to skip deferral for tools Claude needs every turn; `"alwaysLoad": false` defers all of that server's tools behind tool search, except a tool whose own `_meta` says otherwise. Deny `ToolSearch` in permissions to disable the tool. `/context all` shows per-tool token cost ([[context-window]]). The API-level mechanics are on [[advanced-tool-use]].

## Timeouts and output limits

- `MCP_TIMEOUT` sets the server startup timeout, 30 seconds by default: `MCP_TIMEOUT=60000 claude`.
- `CLAUDE_CODE_MCP_STARTUP_WAIT_MS` bounds how long the first turn of a non-interactive session waits for servers that are still connecting (`0` doesn't wait); their tools arrive on a later turn.
- A per-server `"timeout"` in milliseconds overrides `MCP_TOOL_TIMEOUT` for tool calls and caps the whole call even while the server reports progress. Values under 1000 are ignored. With `MCP_TOOL_TIMEOUT` unset the limit is about 28 hours. To give an HTTP, SSE or claude.ai connector server more than the default 60 seconds to start responding to each request, set `MCP_TIMEOUT` or the server's `timeout` above `60000`.
- A call with no response or progress for the idle window aborts. The window is five minutes for remote servers and 30 minutes for stdio; set `CLAUDE_CODE_MCP_TOOL_IDLE_TIMEOUT` (`0` disables it). A longer per-server `timeout` lets its calls stay idle that long; IDE and SDK in-process servers have no idle limit.
- **MCP tasks:** when a server runs a tool call as a task, Claude Code moves it to the background at once and tells Claude the result when it finishes; the terminal does this without feature-flag fetching too. A task's question waits in `/tasks` (Esc means "answer later", sending nothing to the server). `CLAUDE_CODE_DISABLE_MCP_TASK_BACKGROUND` makes Claude Code wait inside the tool call instead; `CLAUDE_CODE_DISABLE_MCP_TASKS=1` turns MCP tasks off. Subagent calls become tasks only from v2.1.331 in interactive terminal sessions that fetch feature flags; VS Code and local desktop sessions need v2.1.331; a task's question can open a form in VS Code on v2.1.346+, and a claude.ai connector's task in the desktop app needs Claude Desktop v18.57950.2+.
- A main-conversation call still running after two minutes moves to a background task listed in `/tasks`. Set `CLAUDE_CODE_MCP_AUTO_BACKGROUND_MS` (`0` disables it). In Code Mode, a call from code waits up to ten minutes before becoming a background task, even if you lower the threshold.
- Output over a fixed 10,000 tokens shows a warning in the transcript viewer. The default maximum is 25,000 tokens (`MAX_MCP_OUTPUT_TOKENS=50000` raises it). Larger text results are saved to a file that Claude reads on demand. Server authors can set `_meta["anthropic/maxResultSizeChars"]` per tool, up to 500,000 characters.
- `_meta["anthropic/requiresUserInteraction"]: true` forces a permission prompt on every call, in every mode, and hooks can't auto-allow it. In `dontAsk` mode or a `-p` run with nothing to answer the prompt, the call is denied.

## Plugin servers, connectors, resources and prompts

- **Plugin servers** start with the plugin. Their tools are named `mcp__plugin_<plugin-name>_<server-name>__<tool-name>`; use that full name in permission rules, `allowed-tools`, subagent `tools` and hook matchers ([[plugins]], [[hooks]]).
- **claude.ai connectors** load automatically when you are signed in with a claude.ai subscription and no API key, `apiKeyHelper` or third-party provider is active. Turn off the ones Claude Code fetches with `"disableClaudeAiConnectors": true` or `ENABLE_CLAUDEAI_MCP_SERVERS=false`; connectors a cloud host delivers stay on, and in desktop app local and SSH sessions the setting applies only from managed settings (Claude Desktop v6.6395.0+). In those desktop sessions the allowlist and `managed-mcp.json` don't filter connectors, while a managed denylist entry can (Claude Desktop v19.9903.0+). In cloud sessions a connector's URL may not match a list entry, so limit the allowlist to managed settings and list only your own servers. Organizations can set connector tools to `ask`, which prompts on every call, or `blocked`, which hides the tool; in a connector your organization limits, a tool without a setting of its own asks before every use.
- **Resources:** type `@` and reference `@github:issue://123` (with `claude -p` a mention stays plain text). Resource lists and `@` suggestions skip MCP Apps UI resources, which can still be read by URI.
- **Skills over MCP** (public beta, v2.1.331+): a server that implements the Skills extension lists skills named `<server>:<skill>`, run as `/docs:pdf report.pdf`. Terminal, VS Code, JetBrains and local desktop sessions support them; `claude -p`, cloud sessions and the Agent SDK don't. On Team and Enterprise plans, `disableDirectMcpSkills` set to `false` turns them on for non-connector servers, including plugin servers; deny them with `Skill(mcp__<server>__*)`.
- **Prompts** appear in the `/` menu as `/servername:promptname (MCP)` and also run as `/mcp__github__pr_review 456`.
- **Elicitation:** servers can request form input or, on 2026-07-28 protocol connections, open a browser-based URL flow mid-task; the `Elicitation` hook can answer automatically.
- **Reserved names:** a server configured as `anthropic-skills` or `claude-ai` lists no skills or prompts (its tools still work); rename it to list them.
- **Channels:** a server declaring `claude/channel` can push events into the session with `--channels` ([[channels]]).

## Managed MCP for organizations

| Pattern | Configure |
| :-- | :-- |
| Disable MCP | `managed-mcp.json` with `{"mcpServers": {}}` |
| Fixed deployment | `managed-mcp.json` listing the servers |
| Provided servers alongside users' own | `managedMcpServers` in managed settings (remote `http`/`sse` over `https://` only, no `${VAR}`) |
| Approved catalog | `allowedMcpServers` plus `allowManagedMcpServersOnly: true` |
| Plugin servers only | `strictPluginOnlyCustomization` including `mcp` |
| Denylist | `deniedMcpServers` |

- `managed-mcp.json` lives at `/Library/Application Support/ClaudeCode/managed-mcp.json` (macOS), `/etc/claude-code/managed-mcp.json` (Linux and WSL) or `C:\Program Files\ClaudeCode\managed-mcp.json` (Windows). It takes exclusive control: user, plugin and `--mcp-config` servers are blocked, and claude.ai connectors are suppressed unless `allowAllClaudeAiMcps` is set. On a self-hosted runner (v2.1.301+), the `claude-code-remote` server still loads with only its repository tools. Server-managed settings can't deliver it. Don't put credentials in it. In local Code tab sessions, servers users add to Claude Desktop still load under an empty map; set `allowedMcpServers` to `[]` with `allowManagedMcpServersOnly: true` and don't set `desktopMcpServersListScope` to `"off"` to block them. By default Claude Desktop checks its `claude_desktop_config.json` servers and extensions against the managed lists in local Code tab sessions only (v5.1231.0+); `desktopMcpServersListScope` widens that to Chat and Cowork or applies only the denylist.
- `allowedMcpServers` doesn't block Claude Code's own Artifacts server (v2.1.337+); `deniedMcpServers` and your organization's Artifacts setting still do. In an organization managed in Anthropic's Enterprise Admin Console, turning off "Allow local MCP servers" stops local servers unless an admin's allowlist names them (v2.1.335+). Hooks receive `built_in` in a server's details, set by Claude Desktop on its own servers (v2.1.337+).
- List entries match by `serverUrl` (with `*` wildcards), `serverCommand` (exact argument array) or `serverName`. A name is a user-chosen label and not a security control. A `deniedMcpServers` entry in managed settings, user settings or `--settings` blocks a server even if the allowlist names it, so users can block servers for themselves. Without `allowManagedMcpServersOnly`, users can extend the allowlist. That lock applies from any admin source, and the managed allowlist then comes from the highest-ranked admin source that sets one.
- `deniedMcpServers` URL entries also block Anthropic-provided servers whose upstream URL matches, and cloud-session and self-hosted-runner connectors; otherwise deny a connector by name. `allowedMcpServers` does not filter `managed-mcp.json` stdio servers that use `${VAR}` only in `env`; use `deniedMcpServers` to keep one off. Open terminal sessions show a notice beginning `Your organization now manages MCP servers on this computer` when the file takes effect. A user's mod can hold a managed server from connecting (v2.1.323+), shown in `/mcp` ([[plugins]]).
- Blocked servers disappear silently from `/mcp`, and `claude mcp add` fails with an enterprise-policy error, so tell users what you block. Setting `OTEL_LOG_TOOL_DETAILS=1` records server and tool names in telemetry. Managed settings delivery is on [[enterprise-admin]].

## MCP specification 2026-07-28

The protocol revision 2026-07-28 (the runtime above negotiates it per server) differs from 2025-11-25 as follows. Claude Code behavior is described in the sections above; this section covers the protocol only.

**Stateless protocol**
- Protocol-level sessions and the `Mcp-Session-Id` header are removed from Streamable HTTP, and list endpoints no longer vary per connection. Servers needing cross-call state use server-minted handles passed as ordinary tool arguments.
- The `initialize` / `notifications/initialized` handshake is removed. Every request carries its protocol version and client capabilities in `_meta` (`io.modelcontextprotocol/protocolVersion`, `io.modelcontextprotocol/clientCapabilities`). Clients SHOULD send `io.modelcontextprotocol/clientInfo` and servers SHOULD return `io.modelcontextprotocol/serverInfo` in result `_meta`. A version mismatch returns `UnsupportedProtocolVersionError`.
- Servers MUST implement `server/discover`, which advertises supported versions, capabilities and identity. Clients MAY call it first to pick a version, or use it as a backward-compatibility probe on stdio.
- `ping`, `logging/setLevel` and `notifications/roots/list_changed` are removed. Log level is set per request with `io.modelcontextprotocol/logLevel` in `_meta`, and servers MUST NOT emit `notifications/message` for requests without it.
- SSE resumability (`Last-Event-ID`, SSE event IDs) is removed. A broken response stream loses the in-flight request, and clients MUST re-issue it with a new request ID.

**Notifications and results**
- `subscriptions/listen` replaces the HTTP GET endpoint and `resources/subscribe` / `resources/unsubscribe`: one long-lived POST-response stream. Clients opt in to `toolsListChanged`, `promptsListChanged`, `resourcesListChanged` and `resourceSubscriptions`; notifications carry `io.modelcontextprotocol/subscriptionId`. Request-scoped notifications such as `notifications/progress` stay on the originating request's stream.
- Every result carries a required `resultType`: `"complete"` or `"input_required"`. Clients treat a missing field from an earlier-protocol server as `"complete"`.
- Results of `server/discover`, `tools/list`, `prompts/list`, `resources/list`, `resources/read` and `resources/templates/list` must include `ttlMs` (freshness hint in milliseconds) and `cacheScope` (`"public"` or `"private"`). Servers SHOULD return tools in a deterministic order for caching.
- Streamable HTTP POST requests require `Mcp-Method` and `Mcp-Name` headers; `x-mcp-header` adds custom headers from tool parameters. `_meta` keys `traceparent`, `tracestate` and `baggage` carry OpenTelemetry trace context.
- `inputSchema` and `outputSchema` accept any JSON Schema 2020-12 keywords, and `structuredContent` accepts any JSON value. A missing resource returns `-32602` instead of `-32002`. Codes `-32020` to `-32099` are reserved for the spec (`HeaderMismatch` -32020, `MissingRequiredClientCapability` -32021, `UnsupportedProtocolVersion` -32022); `-32000` to `-32019` stay implementation-defined.

**Multi round-trip requests and tasks**
- Multi Round-Trip Requests (MRTR) replace server-initiated `roots/list`, `sampling/createMessage` and `elicitation/create`. The server returns an `InputRequiredResult` (`resultType: "input_required"`) whose `inputRequests` list what it needs, and the client retries the original request with `inputResponses`. `notifications/elicitation/complete` and `elicitationId` are removed; servers correlate across retries with their own identifier in `requestState`.
- Tasks are an official extension, `io.modelcontextprotocol/tasks`, declared through the new `extensions` field of client and server capabilities. It polls with `tasks/get`, takes client input through `tasks/update`, drops `tasks/result` and `tasks/list`, and lets servers return task handles unsolicited.

**Authorization**
- Authorization servers SHOULD include `iss` in authorization responses (RFC 9207); clients MUST validate a present `iss` against the recorded issuer before redeeming the code.
- Clients MUST specify an `application_type` in Dynamic Client Registration, key persisted credentials by issuer identifier, never reuse them with another authorization server, and re-register when it changes.
- Dynamic Client Registration (RFC 7591) is Deprecated in favor of Client ID Metadata Documents, and stays available for authorization servers that lack them.

**Deprecations**
- The feature lifecycle has Active, Deprecated and Removed states with a minimum twelve-month deprecation window, tracked in a registry of deprecated features. Deprecated features stay in the spec; new implementations should not adopt them.
- Deprecated now: Roots, Sampling and Logging (migrate to tool parameters, resource URIs or server configuration; direct LLM provider APIs; `stderr` on stdio or OpenTelemetry), the HTTP+SSE transport (use Streamable HTTP), the `includeContext` values `"thisServer"` and `"allServers"` (omit the field or use `"none"`), and Dynamic Client Registration.

Source: the specification changelog. Standards context: [[agent-standards]].

## Troubleshooting

- `/mcp` shows `No MCP servers`: a local-scope server was added in a different project, or a file sits at a path Claude Code doesn't read.
- Failed connection: read the detail in `claude mcp get <name>`, run `curl -I <url>` (401 or 403 means authentication is needed, 404 or 405 means the host is up), or run the stdio command by hand. A missing `--` puts server flags in the wrong place.
- `/mcp` shows how many of a server's tools were left out because the API would reject their input schema, and why. HTTP tool calls dropped mid-call are retried only for read-only or idempotent tools.
- Connected but no tools: usually a missing environment variable; pass `--env KEY=value`.
