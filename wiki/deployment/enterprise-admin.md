---
title: Enterprise Administration
type: how-to
tldr: "Managed settings, policy, OTel, analytics"
sources:
  - raw/docs/official/admin-setup.md
  - raw/docs/official/managed-settings.md
  - raw/docs/official/server-managed-settings.md
  - raw/docs/official/monitoring-usage.md
  - raw/docs/official/analytics.md
  - raw/docs/official/plugins__org.md
  - raw/docs/official/third-party-integrations.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[settings]]", "[[cloud-providers]]", "[[llm-gateways]]", "[[data-and-privacy]]", "[[plugins]]", "[[mcp]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [managed-settings, server-managed-settings, mdm-policy, opentelemetry-monitoring, claude-code-analytics]
---

# Enterprise Administration

Organizations enforce policy through **managed settings**, which sit above every user, project and command-line value ([[settings]]). SSO, SCIM and seat assignment are configured at the Claude account level, not in Claude Code.

| Decision | Where |
|---|---|
| API provider (Teams/Enterprise, Console, Bedrock, Agent Platform, Foundry) | [[cloud-providers]] |
| What to enforce | Below; permission syntax on [[permissions-and-modes]] |
| Usage visibility | Below; spend on [[costs-and-usage]] |
| Data handling | [[data-and-privacy]] |
| Central credentials and audit log | [[llm-gateways]] |

## Delivery mechanisms

| Mechanism | Location | Read | Priority |
|---|---|---|---|
| Server-managed | claude.ai **Admin Settings > Claude Code > Managed settings**, or a Claude apps gateway | Startup, then hourly | Highest |
| MDM / OS policy | macOS `com.anthropic.claudecode` profile (settings under a `Settings` key apply too, and a `cleanupPeriodDays` there deletes older conversations; v2.1.341+); Windows `HKLM\SOFTWARE\Policies\ClaudeCode` (`Settings` value) | Startup, then every 30 min | High |
| File-based | macOS `/Library/Application Support/ClaudeCode/managed-settings.json`; Linux/WSL `/etc/claude-code/managed-settings.json`; Windows `C:\Program Files\ClaudeCode\managed-settings.json` | Startup and on file change | Medium |
| Windows user registry | `HKCU\SOFTWARE\Policies\ClaudeCode` | Every 30 min | Lowest; user-writable, so not an enforcement channel |

Minimal file:

```json
{
  "permissions": {
    "deny": ["Read(./.env)", "Read(./secrets/**)"],
    "disableBypassPermissionsMode": "disable"
  },
  "allowManagedPermissionRulesOnly": true
}
```

- **Drop-ins:** several teams can own parts of a file-based policy in `managed-settings.d/*.json`. These files merge alphabetically after `managed-settings.json`. Single values are replaced, lists are unioned, and nested blocks such as `env` merge key by key. MDM templates for Jamf, Iru, Intune and Group Policy live in the anthropics/claude-code repo under `examples/mdm`.
- **Different policy per group:** a file or MDM profile gives everyone it reaches one policy, so deploy a different file or profile to each group. On Enterprise, server-managed settings can hold one configuration per group (below), and a Claude apps gateway delivers managed settings per IdP group ([[llm-gateways]]). Symbolic links to the file work; a link that leads outside the system directory still applies but raises a warning in `/status` and `claude doctor`. A session that uses an organization service key, which isn't tied to a member, such as a Claude Tag session, doesn't receive server-managed settings.
- **Login keys:** on a machine with an MDM policy or managed settings file, `forceLoginOrgUUID` and `forceLoginMethod` (`"claudeai"` or `"console"`) and the gateway login keys come from that policy or file, not from remote settings; set them there. `customHeadersHelper`, `enforceAnthropicSignIn` and `allowedAdminConsoleOrgUUIDs` are further keys with their own source rules; Claude Code ignores a remote-settings value for `allowedAdminConsoleOrgUUIDs`, and an invalid one is treated as an empty list. If both an MDM policy and a file exist, use the MDM policy.
- **Several sources on one machine:** by default (`managedSourcesBehavior: "first-wins"`) Claude Code uses only the highest-ranked source that carries a policy key. A few keys are read from every admin source anyway, excluding HKCU: the sandbox locks, `allowManagedMcpServersOnly`, `deniedMcpServers`, `disableClaudeAiConnectors`, `false` values of `syncClaudeAiSkills` and `syncClaudeAiPlugins`, `disableDirectMcpSkills` (`true` in any admin source applies; a `false` is read from the highest-ranked source and ignored in HKCU; v2.1.331+), `forceRemoteSettingsRefresh`, the lowest `maxEffortLevel`, and `env`, which merges per variable. Set `"merge"` in the top source to compose all admin sources: lists union, locks take the strictest value, and allowlists such as `availableModels` come whole from the top source.
- **WSL** reads only `/etc/claude-code` unless `wslInheritsWindowsSettings: true` is set in HKLM or the Windows file. On Windows and WSL, an admin policy (HKLM or `managed-settings.json`) that is present but invalid or unreadable still keeps user-writable HKCU and WSL `/etc/claude-code` from applying.
- **Unreadable sources:** a managed file, drop-in or MDM profile that exists but can't be read with no other admin source supplying policy means: OS denial starts sessions without it (recorded in `/status` and `claude doctor`); any other read failure exits every session at startup. Keys with one restrictive value, such as `allowManagedPermissionRulesOnly`, `disableAutoMode` and `skipDangerousModePermissionPrompt`, read as that value when unreadable; `allowedProviders` becomes an empty allowlist, `availableModelsMatch` reads as `exact`, and an invalid `deniedModels` blocks nothing. One invalid `sandbox` field is handled on its own (v2.1.283+): an unreadable deny list withholds the matching allow list. `policyHelper` doesn't take environment variables from user or `--settings` files; set them in managed `env` or the launching shell.
- **Invalid values:** a mistyped value on a boolean lock key such as `disableClaudeAiConnectors` or `allowManagedPermissionRulesOnly` still applies the lock, and startup names the key. A mistyped `maxEffortLevel` or `forceLoginMethod` draws a warning (v2.1.340+). One invalid nested value in managed `permissions`, `autoMode`, `worktree` or `attribution` drops only that value; the rest of the block applies. An invalid `strictKnownMarketplaces` is enforced as an empty allowlist, `disableSideloadFlags` is treated as `true`, `syncClaudeAiPlugins` as `false`, and invalid individual entries in either marketplace list are stripped (v2.1.277+).
- **Surfaces:** managed settings reach the terminal, the IDE extensions, the desktop Code tab and Agent SDK sessions. Anthropic-hosted cloud sessions receive **only server-managed settings**, and Cowork sessions never fetch them; claude.ai itself checks the console's marketplace allowlist and blocklist when anyone adds a git marketplace on claude.ai or in Cowork. A developer's `--model` or `ANTHROPIC_MODEL` still picks a session model under a managed `model`, so deploy `availableModels` if you need a lock.

### Server-managed settings

- **Requirements:** Teams or Enterprise, the Owner or Primary Owner role, and clients that connect to `api.anthropic.com` with a Team/Enterprise OAuth login, `CLAUDE_CODE_OAUTH_TOKEN`, or a directly configured API key.
- **When the fetch is skipped:** `apiKeyHelper` keys and exported `CLAUDE_CODE_USE_*` or custom `ANTHROPIC_BASE_URL` values skip it. Bedrock, Agent Platform, Foundry and Claude Platform on AWS fleets get equivalent remote delivery from a Claude apps gateway. If the provider or gateway is set at claude.ai under **Organization settings > Desktop 3P**, the Enterprise Admin Console guide says which settings take priority.
- **Approval dialogs:** in v2.1.315+ Claude Code skips the dialog and applies settings without asking when it fetches them from `api.anthropic.com` with a saved Team or Enterprise login and the machine's `forceLoginOrgUUID` is unset or includes that organization. Sessions that fetch with an API key, `CLAUDE_CODE_OAUTH_TOKEN` or a gateway sign-in still ask. When asked: hooks, shell-command settings (`apiKeyHelper`, `statusLine`, `otelHeadersHelper`), sensitive `env` variables and several sandbox settings require the user to approve a security dialog. Rejecting it exits Claude Code, and the startup question opens on "No, exit Claude Code".
- **Empty server settings:** MDM and `managed-settings.json` rules still apply when server-managed settings hold nothing valid, except `cleanupPeriodDays`, and they can stop startup (`sandbox.failIfUnavailable`; v2.1.341+).
- **Fail-closed:** `forceRemoteSettingsRefresh: true` makes the CLI exit when a fresh fetch fails. `claude auth` subcommands are exempt.
- **Limitations:** no `managed-mcp.json` delivery; `policyHelper` and `wslInheritsWindowsSettings` are not honored.
- **Group configurations (Enterprise):** under **Organization settings > Claude Code > Managed settings**, add one configuration per group (SCIM-synced or custom), rank them, and set an **Everyone else** catch-all. A member gets only the highest-ranked configuration among their groups, which never merges with another configuration or with the organization-wide one, so each must hold every setting that group needs. **Check effective settings** shows who gets what; **Switch to group-based configurations** activates the mode (members receive it within about an hour), and without a catch-all, members who match no group get no server-managed settings. To loosen policy for a group, use an IdP-synced group so members can't add themselves. Cloud sessions use the catch-all's `availableModels` (from the organization-wide configuration if there is no catch-all); on Enterprise, claude.ai doesn't apply a server-managed `availableModels` list to Cowork. Each configuration's **Advanced** tab has a version menu with **Restore this version**; a deleted configuration can't be restored. The beta Claude Code Managed Settings API (Admin API key from the Primary Owner) copies a setting into every configuration from a script, one full-settings request per configuration. Group configurations are unavailable when the organization has HIPAA enabled. Replacing your SCIM directory doesn't carry group configurations over to the new groups, so add them again. Before moving from Enterprise to Team, copy the settings members need into the organization-wide configuration and switch to organization-wide mode.
- **Cache and startup:** cached settings expire 24 hours after the last successful fetch; if the fetch fails first, Claude Code warns and applies the cache. Anthropic usually requires settings before a session starts for a Team or Enterprise login saved by the CLI or VS Code extension (v2.1.259+): an expired sign-in needs `claude auth login` ([[install-and-setup]]); with expired or no cached settings the session usually can't start (one that does start runs without server-managed settings). Set `HTTPS_PROXY` (not only `ALL_PROXY`) in a managed `env` block, the shell or user settings when the fetch needs a proxy.
- **Console API keys:** a Console key belongs to a separate Console organization, so claude.ai server-managed settings don't reach it (a CI job, for example). Use a `claude setup-token` OAuth token in `CLAUDE_CODE_OAUTH_TOKEN` (not with `--bare`) or deploy a managed settings file.
- **Helper conflict (v2.1.314+):** when server-managed settings are selected, a machine's `apiKeyHelper` isn't in effect, and a session that would use a saved claude.ai login is refused if the file turns on a cloud provider or any source sets a non-Anthropic API address.
- **Security model:** it is a client-side control, not a security boundary. On unmanaged devices, a user can bypass it by setting a third-party provider variable or editing the cache. MDM-protected endpoint settings are stronger.
- **Audit:** events for settings changes come through the compliance API or audit log export.

## What to enforce

| Control | Keys |
|---|---|
| Permission rules and lockdown | `permissions.allow`, `permissions.deny`, `allowManagedPermissionRulesOnly`, `permissions.disableBypassPermissionsMode` |
| Starting mode, auto mode off | `permissions.defaultMode`, `permissions.disableAutoMode` |
| OS sandbox with domain allowlist | `sandbox.enabled`, `sandbox.network.allowedDomains`, `sandbox.network.allowManagedDomainsOnly` |
| Org-wide instructions | `claudeMd`, or a managed CLAUDE.md file |
| MCP servers ([[mcp]]) | `disableDirectMcpSkills` (`false` turns on skills from MCP servers other than claude.ai connectors for Team and Enterprise, `true` turns them off), `allowedMcpServers`, `deniedMcpServers`, `allowManagedMcpServersOnly`, `managedMcpServers`, `managed-mcp.json`; `allowClaudeInChromeWithManagedMcp` lets `claude --chrome` run beside an exclusive `managed-mcp.json` |
| Plugin sources ([[plugins]]) | `strictKnownMarketplaces`, `blockedMarketplaces`, `disableSideloadFlags`, `disableCommandPluginSources`, `pluginSuggestionMarketplaces`, `pluginTrustMessage` |
| Customization only via plugins or managed | `strictPluginOnlyCustomization` (locking skills also stops claude.ai-synced skills) |
| claude.ai sync | `syncClaudeAiSkills`, `syncClaudeAiPlugins` set to `false` (a `[]` marketplace allowlist doesn't stop synced plugins) |
| Hooks | `allowManagedHooksOnly`, `allowedHttpHookUrls` |
| claude.ai skill and plugin sync | `syncClaudeAiSkills`, `syncClaudeAiPlugins` (each honors only `false`) |
| Login method | `forceLoginMethod`: applies in the VS Code extension, Agent SDK, `claude setup-token` and `/install-github-app`; don't rely on `claudeai` or `console` to block other logins at the terminal's interactive login screen |
| Login organization | `forceLoginOrgUUID`: checked for claude.ai logins in the terminal, VS Code extension and Agent SDK; not for Claude Console logins or gateway sign-in |
| Login credentials | With either login key set, `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` and `apiKeyHelper` sessions are blocked at startup |
| Background agents | `disableAgentView`, or `processWrapper` for a corporate launcher |
| Models and effort | `availableModels`, `availableModelsMatch` (`"exact"` allows only the version an entry names), `deniedModels`, `enforceAvailableModels`, `maxEffortLevel`, `lockedEffortLevel` ([[models-and-effort]]) |
| API providers (v2.1.285+) | `allowedProviders`, see below |
| Versions | `minimumVersion` (blocks downgrades), `requiredMinimumVersion`/`requiredMaximumVersion` (refuses to start outside the range) |
| Telemetry to Anthropic | `env` with `DISABLE_TELEMETRY` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` ([[data-and-privacy]]) |

**`allowedProviders`** lists the services a machine may reach Claude through; a session on an unlisted provider is refused at startup, at login and on the next API contact. Entries: `"anthropic"` (Anthropic's own host; Desktop's local Cowork counts as `"anthropic"`, so omit it and Cowork is refused), `"bedrock"`, `"vertex"` (Agent Platform), `"foundry"`, `"anthropicAws"`, `"anthropicGoogleCloud"`, `"mantle"` (list `"bedrock"` and `"mantle"` together when both run), `"customEndpoint"` and `"gateway"` (a Claude apps gateway sign-in). Unknown entries are dropped; an empty list, or one with only unknown entries, refuses every provider. `"customEndpoint"` admits a gateway only for the exact `ANTHROPIC_BASE_URL` (or provider endpoint variable such as `ANTHROPIC_BEDROCK_BASE_URL`) value pinned in managed `env`. A machine-set list and a server-managed list combine as an intersection, so server-managed settings can narrow but never widen it. Pair `"anthropic"` with `forceLoginMethod` or `forceLoginOrgUUID` to restrict the sign-in.

Permission rules and sandboxing work at different layers. Denying WebFetch doesn't stop `curl` through an allowed Bash; Bash sandboxing can limit which hosts those commands reach, but it isn't a security boundary ([[sandboxing-and-security]]). On Enterprise plans that sign in through claude.ai or the Anthropic API, the admin console can also disable models (enforced server-side), set a default model and cap effort. Those controls don't reach cloud-provider sessions.

In an organization managed in Anthropic's Enterprise Admin Console, `/login` can sign in to an Amazon Bedrock proxy through your identity provider once an admin has registered the `/gateway-sign-in/callback` address (v2.1.336+). Signing in keeps the computer's managed allow rules and default mode, and its status line and MCP server list unless the console has its own (v2.1.337+). `/logout` is available on Bedrock, Vertex and Foundry there (v2.1.340+). Managed hooks, managed MCP servers and credential helpers no longer receive an `ANTHROPIC_BASE_URL` the console sets, and Bedrock connections in AWS GovCloud with no base URL use the FIPS endpoints (v2.1.336+).

## Verify enforcement

Have a developer run `/status`. `Setting sources` shows `Enterprise managed settings` with the selected source: `(remote)`, `(plist)`, `(HKLM)`, `(file)`, `(drop-ins)`, `(HKCU)`, `(parent process)`, `(helper)`, or a list ending `, merged`. A `Skipped sources` line names any source that was found but not selected (v2.1.242+); on v2.1.336+ a `Partly applied sources` line names one whose settings apply alongside the organization's for a developer signed in to an Enterprise Admin Console organization. On v2.1.242+, if no line names your managed file or MDM policy, check its location for the OS and that it holds a policy key, not only control keys; if none names server-managed settings, run `claude doctor`. `claude doctor` lists dropped entries, and shows `Managed settings (remote)` (the fetch outcome) and `Organization policy` lines. Both `/status` and `claude doctor` name the source and key when an admin source sets `allowManagedMcpServersOnly` or `allowedMcpServers` and that value isn't the one in force. An unparseable managed file stops Claude Code from starting.

## HIPAA-ready organizations

Enterprise organizations with the HIPAA configuration applied get restricted Claude Code (local mode) features, and only direct claude.ai Enterprise sign-ins are eligible. Setup and verification are on [[data-and-privacy]].

## Distribute and restrict plugins

Under `first-wins`, if server-managed settings deliver any policy key, plugin keys in MDM or a file on that machine are ignored. Marketplace authoring is on [[plugin-marketplaces]].

- **Require plugins:** managed `extraKnownMarketplaces` plus `enabledPlugins` (`"code-formatter@your-marketplace": true`) install them at the next session start; users can't disable them. `false` in managed `enabledPlugins` blocks a plugin at every scope and hides it. `claude-plugins-official` needs no marketplace entry when one of its plugins is enabled. `CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1` makes `-p` runs wait for installs.
- **Per repository:** the same two keys in `.claude/settings.json`. Marketplaces register only after the contributor trusts the folder; plugins with external sources still need `claude plugin install <name>@<marketplace> --scope project`.
- **claude.ai:** The plugins page in **Organization settings** turns plugins on for members' accounts; they reach Claude Code as synced plugins and don't set any of these keys.
- **Containers and CI:** run `claude plugin marketplace add` and `claude plugin install` with `CLAUDE_CODE_PLUGIN_CACHE_DIR=/opt/claude-seed` at build time, then set `CLAUDE_CODE_PLUGIN_SEED_DIR=/opt/claude-seed` at runtime. Seeds are read-only and still need `enabledPlugins`.
- **Allowlist:** `strictKnownMarketplaces` (alias `allowedMarketplaces`) unset means no restriction, `[]` blocks every source including the official one, and a list admits only matching sources. Entries are `github` (with `owner/*` wildcards), `git`, `url`, `file`, `directory`, `hostPattern` and `pathPattern` regexes, and `{ "source": "skills-dir" }`, without which skills-directory plugins stop loading. The allowlist registers nothing and doesn't cover `--plugin-dir`.
- **Blocklist:** `blockedMarketplaces` is checked first and matches more loosely (canonicalized git URLs, `github` and `git` forms equivalent, no `ref` means all refs).
- **Enforcement:** both lists apply before any download and again at session start, so an installed plugin from a no-longer-allowed source stops loading. While either is active, a plugin whose marketplace can't be found doesn't load.
- **Other keys:** `disableSideloadFlags` rejects `--plugin-dir`, `--plugin-url`, `--agents`, the SDK `plugins` option, non-SDK `--mcp-config` and `CLAUDE_CODE_PLUGIN_DIRS`. `allowManagedPermissionRulesOnly` (v2.1.284+) also ignores the `allowed-tools` field of plugin skills and commands, except for plugins from managed `extraKnownMarketplaces` or `strictKnownMarketplaces` entries, your organization's claude.ai marketplaces, Anthropic's official sources and session-only plugins. `disableCommandPluginSources` blocks `command` sources and marketplace `headersHelper` commands (defaults to `allowManagedHooksOnly`). `pluginTrustMessage` appends text to the trust warning in the `/plugin` details pane, and on v2.1.339+ shows it after `/plugin install` with `name@marketplace` or a git address. `CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL` in managed `env` stops auto-registering the official marketplace.
- **Updates:** a managed `autoUpdate` value on an `extraKnownMarketplaces` entry overrides the user's toggle. `DISABLE_AUTOUPDATER` in managed `env` stops plugin and Claude Code updates; add `FORCE_AUTOUPDATE_PLUGINS` to keep plugin updates.
- **Audit:** OTel `claude_code.plugin_installed` and `claude_code.plugin_loaded` events (third-party names redacted unless `OTEL_LOG_TOOL_DETAILS=1`), and on Enterprise the Analytics API's `GET /v1/organizations/analytics/plugins` for per-plugin install and invocation counts.

A common lockdown allowlists `anthropics/claude-plugins-official`, `your-org/*` and `skills-dir`, registers both in `extraKnownMarketplaces` (the official one self-registers only in interactive sessions, and never again on a machine that once blocked it), and sets `disableSideloadFlags: true`.

## Monitor with OpenTelemetry

OTel export works on every provider and is opt-in:

```json
{
  "env": {
    "CLAUDE_CODE_ENABLE_TELEMETRY": "1",
    "OTEL_METRICS_EXPORTER": "otlp",
    "OTEL_LOGS_EXPORTER": "otlp",
    "OTEL_EXPORTER_OTLP_PROTOCOL": "grpc",
    "OTEL_EXPORTER_OTLP_ENDPOINT": "https://collector.example.com:4317",
    "OTEL_EXPORTER_OTLP_HEADERS": "Authorization=Bearer example-token"
  }
}
```

- **Where to set it:** project and local settings can't turn export on, set its endpoint or capture content, so put these variables in managed or user settings ([[environment-variables]]). A repository can still set an exporter to `none`. While `otelHeadersHelper` fails, nothing is exported and interactive sessions warn once.
- **Protocol default:** `OTEL_EXPORTER_OTLP_PROTOCOL` defaults to `http/protobuf` for a valid `http://` or `https://` endpoint (v2.1.323+); a gRPC endpoint such as `http://localhost:4317` needs `grpc`. The Cowork OpenTelemetry form in the admin console's Data and privacy settings applies to Cowork sessions only, not the CLI or Code tab.
- **Enterprise Admin Console collector:** terminal sessions that export to an **OTLP endpoint** set under **Telemetry & updates** in the console ignore your endpoint, protocol and gRPC certificate variables, even `OTEL_EXPORTER_OTLP_ENDPOINT` in managed settings; use the `http/protobuf` or `http/json` certificate variables, and `NODE_EXTRA_CA_CERTS` for a private CA. `/status` on v2.1.331+ shows a **Telemetry** row for them. The locking and SIEM notes below don't apply to those sessions.
- **Locking the collector:** a managed `OTEL_EXPORTER_OTLP_ENDPOINT`, protocol or headers value strips conflicting developer-set per-signal variables. Exporter selectors are not locked unless you set them in managed settings too.
- **Metrics:** `claude_code.session.count`, `lines_of_code.count`, `pull_request.count`, `commit.count`, `cost.usage` (USD), `token.usage`, `code_edit_tool.decision` and `active_time.total`, all prefixed `claude_code.`.
- **Events and spans:** `claude_code.user_prompt`, and `claude_code.managed_settings_resolved`, which reports the managed-settings sources in effect and the policy helper's state; `OTEL_LOG_MANAGED_SETTINGS=1` adds the redacted settings and their digests. Request events and spans carry an `effort` attribute. `hook_execution_complete` reports hook output sizes and how many oversized outputs were saved to a file.
- **Privacy defaults:** prompt text, assistant responses, tool arguments, tool content and raw API bodies are off until you set `OTEL_LOG_USER_PROMPTS`, `OTEL_LOG_ASSISTANT_RESPONSES`, `OTEL_LOG_TOOL_DETAILS`, `OTEL_LOG_TOOL_CONTENT` or `OTEL_LOG_RAW_API_BODIES`. With OAuth, `user.email` is included, sent only to your collector. `OTEL_LOG_TOOL_DETAILS=1` also puts real agent, skill, plugin and MCP server names on cost and token metrics.
- **Tool content:** `OTEL_LOG_TOOL_CONTENT=1` adds a `tool.output` span event on `claude_code.tool` for successful Read and Bash calls, carrying file text or command output; Edit and Write record one only with `OTEL_LOG_TOOL_DETAILS=1` as well, and MCP tools, WebFetch and WebSearch record one too (v2.1.283+). Each attribute is cut at the 60 KB content limit. Under detailed beta tracing, `OTEL_LOG_USER_PROMPTS=1` also gates `new_context`, which carries tool results on the `claude_code.llm_request` span.
- **Raw bodies:** `OTEL_LOG_RAW_API_BODIES=file:<dir>` writes untruncated bodies to that directory and appends one content-free line per successful response to `<dir>/index.jsonl`, linking each response file to its request file and to the transcript message it became. Pair the two events by `request_body_id`.
- **Host identity:** `OTEL_RESOURCE_INCLUDE_HOST=1` (v2.1.326+; managed settings, user settings or shell, not project or local) adds `host.name` and `host.id` (the OS machine ID, unhashed) to the resource block of metrics, events and traces. It is off by default and shows users no notice; in a Desktop SSH session, set it on the remote machine.
- **Cardinality:** trim attributes with `OTEL_METRICS_INCLUDE_SESSION_ID`, `OTEL_METRICS_INCLUDE_ACCOUNT_UUID` and similar flags.
- **Debugging:** if nothing arrives, run `claude --debug-file <path>` (or `claude --debug`) and look for `[3P telemetry]` errors.

## Analytics dashboards

| Plan | Dashboard | Contents |
|---|---|---|
| Teams / Enterprise | claude.ai/analytics/claude-code (Admins, Owners) | Lines accepted, accept rate, DAU/sessions, contribution metrics, leaderboard, CSV export |
| Console | platform.claude.com/claude-code (UsageView permission) | Lines accepted, accept rate, activity, estimated spend, per-member table |

- **Contribution metrics** (public beta) need a GitHub admin to install github.com/apps/claude, then an Owner to enable Claude Code analytics and GitHub analytics. Data appears within about 24 hours. They support GitHub Cloud and Enterprise Server, and are unavailable with ZDR.
- **Attribution:** sessions from 21 days before to 2 days after a merge are matched, and code rewritten by more than 20% isn't counted.- **APIs:** the Enterprise Analytics API uses a Primary Owner key with `read:analytics`; Console organizations use the Claude Code Analytics API with an Admin key.
- **Not available:** there is no analytics dashboard on cloud providers. Per-user token and cost numbers come from OTel or the Teams/Enterprise spend report.

## Drive adoption

Invest in CLAUDE.md files, offer a one-click install, start people on codebase Q&A and small planned fixes, pin model versions on cloud providers, and check a central `.mcp.json` into repositories. For onboarding problems: `/logout` then `/login` switches accounts; a missing enterprise auth option needs `claude update` and a terminal restart; "You haven't been added to your organization yet" means to confirm the member was added the way your provisioning mode (JIT or SCIM) requires and that a seat is available.
