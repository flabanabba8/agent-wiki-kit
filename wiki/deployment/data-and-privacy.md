---
title: Data Usage, Retention and Privacy
type: reference
tldr: "Training, retention, ZDR, telemetry opt-outs"
sources:
  - raw/docs/official/data-usage.md
  - raw/docs/official/zero-data-retention.md
  - raw/docs/official/legal-and-compliance.md
  - raw/docs/official/managed-settings.md
  - raw/docs/official/third-party-integrations.md
  - raw/docs/official/admin-setup.md
  - raw/docs/official/hipaa-setup.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
related: ["[[enterprise-admin]]", "[[sandboxing-and-security]]", "[[cloud-providers]]", "[[llm-gateways]]", "[[sessions-and-checkpoints]]"]
created: 2026-09-15
updated: 2026-12-07
confidence: high
last_verified: 2026-12-07
aliases: [hipaa, hipaa-setup, hipaa-configuration, baa, zero-data-retention, zdr, data-retention, disable-telemetry, claude-code-privacy]
---

# Data Usage, Retention and Privacy

This page covers what Anthropic does with Claude Code data: training, how long data is kept, Zero Data Retention (ZDR), and the telemetry Claude Code sends plus how to turn it off. For the security model and sandboxing, see [[sandboxing-and-security]]. For the OpenTelemetry data you export to *your own* collector, see [[enterprise-admin]].

## Training

| Account | Policy |
|---|---|
| Consumer (Free, Pro, Max, Ultra) | Your choice. When the model-improvement setting is on, data is used to train new models, including Claude Code usage |
| Commercial (Team, Enterprise, API, 3rd-party platforms, Claude Gov) | Anthropic does not train generative models on code or prompts sent to Claude Code, unless the customer opts in, for example through the Development Partner Program (first-party API only, not Bedrock or Agent Platform) |

Session quality survey responses, including any transcript you choose to share, don't affect training preferences and can't be used for training.

## Retention

| Data | Retention |
|---|---|
| Consumer, model improvement allowed | 5 years |
| Consumer, model improvement not allowed | 30 days (change at claude.ai/settings/data-privacy-controls) |
| Commercial standard | 30 days |
| Commercial with ZDR | Not stored after the response returns (see below) |
| `/feedback`, `/bug` and `/share` transcripts | 5 years |
| Transcript shared from the session survey follow-up | Up to 6 months |
| ZDR sessions flagged for a policy violation | Inputs and outputs up to 2 years |
| Local transcripts in `~/.claude/projects/` (plaintext) | 30 days by default; set `cleanupPeriodDays`. Desktop and Cowork transcripts are exempt by default; `desktopSessionCleanupPeriodDays` sets their limit |

You can delete individual cloud sessions ([[claude-code-on-the-web]]), which permanently removes their event data. Local session storage is described on [[sessions-and-checkpoints]].

## Data flow and encryption

Claude Code runs locally and sends prompts and model outputs over TLS 1.2+. Encryption at rest depends on the provider:

| Provider | At rest |
|---|---|
| Anthropic API | AES-256 disk encryption; ZDR for no server-side persistence |
| Amazon Bedrock | AES-256 with AWS-managed keys; customer-managed keys via AWS KMS |
| Google Cloud's Agent Platform | Google-managed keys; CMEK available |
| Microsoft Foundry | Depends on the deployment's hosting option. Hosted on Azure: see the Foundry hosting-options docs for where data is processed and stored. Hosted on Anthropic: AES-256 on Anthropic infrastructure |

In Anthropic-hosted cloud sessions:

- The repository is cloned into an isolated VM.
- GitHub credentials are stored encrypted on Anthropic's servers and never enter the VM; GitHub traffic goes through an Anthropic proxy that attaches them server-side.
- All outbound traffic goes through an audit-logging security proxy.
- Anthropic stores the session transcript so you can return to it, and session data follows your account's retention policy.

With Remote Control, execution stays local, but the transcript is stored on Anthropic servers while you're connected. When CMEK is in use and traffic routes through an LLM gateway or custom `ANTHROPIC_BASE_URL`, CMEK doesn't cover Claude Code's operational telemetry. Deliver `DISABLE_TELEMETRY` through managed settings to turn that telemetry off ([[llm-gateways]]).

## Telemetry and opt-outs

| Stream | What it contains | Opt out |
|---|---|---|
| Metrics | Latency, reliability, usage patterns; never code, prompts or file paths. Goes to Anthropic and third-party logging | `DISABLE_TELEMETRY=1` |
| Error reports | Internal errors and stack traces, with secrets, paths and emails redacted, sent to a third-party tracker. On only for Pro, Max and Ultra sign-ins connecting directly to the Claude API without a ZDR or HIPAA agreement | `DISABLE_ERROR_REPORTING=1` |
| `/feedback` reports | A copy of conversation history including code, stored in Google Cloud Storage; optionally a public GitHub issue | `DISABLE_FEEDBACK_COMMAND=1` |
| Session quality surveys | The rating only. Transcripts upload only if you answer **Yes** to the follow-up | `CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY=1`, or `feedbackSurveyRate` (0–1) |
| WebFetch domain check | The hostname only (not path or content), sent to `api.anthropic.com`; cached 5 minutes | `skipWebFetchPreflight: true` in settings |
| Official marketplace auto-install | — | `CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL` |

`CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` turns off metrics, error reports, `/feedback` and surveys in one step. It does not cover the WebFetch check or marketplace auto-install. `DISABLE_TELEMETRY`, `DO_NOT_TRACK` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` each also disable the survey. `DISABLE_TELEMETRY` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` also stop feature-flag fetching, which makes Remote Control, default auto mode and other flag-gated features unavailable; `DISABLE_ERROR_REPORTING` doesn't. `CLAUDE_CODE_DISABLE_FEATURE_FLAGS` stops feature-flag fetching alone, leaving telemetry on, and every flag then takes its built-in default. If you collect survey ratings through your own OTel collector, `CLAUDE_CODE_ENABLE_FEEDBACK_SURVEY_FOR_OTEL=1` re-enables the survey and sends ratings only there.

`/bug` and `/feedback` reports carry only the model-behavior parameters of the last API request — model, system prompt and tools — and omit request metadata and `CLAUDE_CODE_EXTRA_BODY` fields.

### Defaults by provider

| Service | Claude API | Agent Platform / Bedrock / Foundry / Claude Platform on AWS |
|---|---|---|
| Metrics | On | Off |
| Error reports | On for Pro, Max and Ultra sign-ins, otherwise off | Off |
| `/feedback` reports | On | Off; written to `~/.claude/feedback-bundles/` instead |
| Session quality surveys | On | On |
| WebFetch domain check | On | On |

- **Claude apps gateway:** a signed-in session disables usage analytics, error reporting and survey ratings to Anthropic, with no setting to re-enable them. The survey's Yes answer writes a local bundle instead of uploading.
- **Host-managed providers:** when a host platform sets `CLAUDE_CODE_PROVIDER_MANAGED_BY_HOST`, metrics default to on for the cloud providers.

### Turn telemetry off for everyone

Deliver the variable through managed settings rather than relying on shells ([[enterprise-admin]]):

```json
{ "env": { "DISABLE_TELEMETRY": "1" } }
```

A value of `1` applies without an approval dialog. It also stops the usage data that feeds your organization's analytics dashboard, and disables feature-flag fetching for those developers.

## Zero Data Retention

With ZDR enabled, Anthropic processes Claude Code prompts and responses in real time and does not store them after the response returns, except where law or misuse prevention requires it.

- **Availability:** qualified Claude for Enterprise accounts only. ZDR isn't part of the standard plan and can't be turned on in admin settings; request it through sales or your account team. It is enabled **per organization**, so new organizations need their own enablement, and every enablement is audit-logged. Pay-as-you-go API ZDR customers can move to Enterprise and keep ZDR.
- **Cloud providers:** ZDR on Enterprise covers only Anthropic's direct platform. On Bedrock, Agent Platform and Foundry, the provider's own agreement governs retention ([[cloud-providers]]).
- **Coverage:** Claude Code inference for requests that authenticate into the ZDR organization. Personal accounts and keys from other organizations aren't covered; deploy `forceLoginMethod` and `forceLoginOrgUUID` to pin logins to the ZDR organization.
- **Not covered:** claude.ai chat, Cowork, Claude Code Analytics metadata (emails, usage stats), user and seat management data, and third-party tools or MCP servers.
- **Disabled under ZDR** (blocked in the backend): cloud sessions (including those started from the Desktop app), Claude Tag, Artifacts (including Claude Docs and Claude Sheets), feedback submission (`/feedback`, `/bug`, `/share`) and Remote Control. Contribution metrics are also unavailable, so the analytics dashboard shows usage only.
- **Also not covered:** artifacts in chat and Cowork, including Claude Docs and Claude Sheets (kept until deleted unless your organization sets a retention period) and the Claude in Chrome extension; Artifacts and Claude in Chrome aren't available in Claude Code with ZDR.
- **Models:** Claude Fable 5.2, Fable 5.1 and Fable 5 are Covered Models that require data retention by default. Where a ZDR organization can't use them, they are hidden or disabled in `/model`, and the `best` alias resolves to Opus.

### ZDR admin features on Enterprise

- Per-user cost controls
- The analytics dashboard
- Server-managed settings
- Audit logs

## HIPAA configuration

An organization setting on Claude Enterprise for organizations with PHI and a BAA. It applies to Claude Code (local mode: terminal and the Desktop Code tab) and Cowork (local mode), not to the VS Code or JetBrains extensions. The Primary Owner applies it; an administrator prepares computers.

**Eligible connections.** Only a Claude Enterprise sign-in connecting directly to the Claude API qualifies. Bedrock, Agent Platform, Foundry, Claude Platform on AWS, a Claude apps gateway, an LLM gateway or custom `ANTHROPIC_BASE_URL`, `ANTHROPIC_AUTH_TOKEN` or `apiKeyHelper` without an Enterprise sign-in, and Console API keys or federation credentials don't. `/status` shows `Login method` as `Claude Enterprise account` plus `Organization`; an `API provider` or `Anthropic base URL` line means an ineligible connection.

**Prepare computers**

- Minimum versions: Claude Code v2.1.285 and Claude Desktop v2.19675.0. Anthropic's servers reject older versions for HIPAA organizations (Claude Code shows an `API Error`; Desktop shows **Update required**), and the minimum rises over time.
- Allow over HTTPS port 443, as whole hosts: `api.anthropic.com` (API, telemetry and the organization policy), `claude.ai`, `claude.com` and `platform.claude.com` (sign-in), `sso.claude.com` (single sign-on), `downloads.claude.ai` (installer and updates) and `mcp-proxy.anthropic.com` (claude.ai connectors); see [[network-config]]. Claude Code fetches the organization policy at startup and about hourly; a corporate HTTPS proxy is fine if it reaches these hosts.
- Deploy managed settings ([[enterprise-admin]]):

```json
{
  "forceLoginMethod": "claudeai",
  "forceLoginOrgUUID": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx",
  "allowedProviders": ["anthropic"],
  "cleanupPeriodDays": 30
}
```

`forceLoginOrgUUID` exits Claude Code at startup for claude.ai sign-ins from another organization, so check the value. With either login key set, sessions authenticating through `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN` or `apiKeyHelper` are refused. `cleanupPeriodDays` isn't limited by the configuration, so set it in managed settings to override a developer's value. Gaps: Console sign-ins and federation credentials aren't checked by `forceLoginOrgUUID`; repeat the keys in server-managed settings if you use them; versions before v2.1.285 ignore `allowedProviders`, and v2.1.163 through v2.1.284 can be stopped with `requiredMinimumVersion` set to `"2.1.285"`. A fuller `managed-settings.json` is `settings-hipaa.json` in the settings examples repository. Claude Desktop sign-in needs `forceLoginOrgUUID` in the Desktop policy separately; with it only in Claude Code's managed settings, a developer already using a Claude API key or Console account in Desktop can keep running Code tab sessions with it.

**Confirm on a computer.** After restart (a running session picks it up within about an hour): the startup notice `Per your organization's policy, some features are limited · /status for details`, a `HIPAA configured` footer tag, `HIPAA` on the `Organization configuration` line in `/status`, and a **HIPAA configured** label in Desktop. Applying the configuration turns the Code tab off until an Owner re-enables the **Desktop** toggle under Organization settings > Claude Code. If `HIPAA` is missing, check the account and connection, then the `Organization policy` line in `/status` or `claude doctor` (a blocked policy fetch), then whether the Primary Owner applied it.

**What developers notice.** WebFetch is unavailable (web search still works); `--cloud`, `/teleport` and Remote Control are refused; `/feedback` and `/bug` are unavailable; artifacts can't be published; MCP tool search is off (neither `ENABLE_TOOL_SEARCH` nor managed settings restores it); Claude Code removes Anthropic credentials such as `ANTHROPIC_API_KEY` and `ANTHROPIC_AUTH_TOKEN` from the environment of commands, hooks and MCP servers it starts (cloud provider and GitHub credentials stay); and the status persists after `/login` to another organization until restart.

**Local data.** Securing and deleting it is the organization's job. The retention sweep runs only when someone starts Claude Code. With the configuration applied, Claude Desktop deletes local Code tab sessions inactive longer than `cleanupPeriodDays`, including starred ones, only while it runs. To delete a developer's session data now, run `claude purge --all --yes` (v2.1.288 or later; v2.1.126 through v2.1.287 use `claude project purge --all --yes`); it deletes transcripts, auto memory, `tasks/`, `debug/`, `file-history/`, `history.jsonl` and project entries in `~/.claude.json`, but leaves paths such as `paste-cache/`, and it deletes only data on that computer. Removing a seat or `/logout` deletes nothing locally; wipe the computer with device management to offboard.

## Compliance

- **BAA:** a Business Associate Agreement extends to Claude Code in two configurations: the HIPAA configuration (Claude Code CLI or the Desktop Code tab with a Claude Enterprise account, below) or ZDR enabled for the organization. Under the HIPAA configuration, cloud sessions, Remote Control, Claude Code in the mobile app, and Claude Code through a third-party cloud provider or gateway aren't covered.
- **Terms:** Commercial Terms govern Team, Enterprise and API users; Consumer Terms govern Free, Pro, Max and Ultra users. Existing commercial agreements apply whether you use the Claude API directly or through Bedrock or Agent Platform.
- **Certifications and API logging controls:** see the Anthropic Trust Center.
