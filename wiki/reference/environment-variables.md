---
title: Environment Variables
type: reference
tldr: "Claude Code env vars grouped by purpose"
sources:
  - raw/docs/official/env-vars.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[settings]]", "[[cloud-providers]]", "[[llm-gateways]]", "[[enterprise-admin]]", "[[cli-reference]]", "[[troubleshooting]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [env-vars, claude-code-env, environment-variable-list, anthropic-env-vars]
---

# Environment Variables

Many variables also have a settings key ([[settings]]) or CLI flag ([[cli-reference]]); rare variants are summarized by pattern.

## Setting and precedence

- **Shell:** `export API_TIMEOUT_MS="1200000"` before `claude`; read at startup.
- **Settings file:** under `"env"` in `~/.claude/settings.json` (user), `.claude/settings.json` (project, checked in), `.claude/settings.local.json` (user, this project) or managed settings (organization). A running session applies saved changes except startup-only features such as OpenTelemetry; removals take effect next launch.
- A settings `env` value beats the shell; between files normal precedence applies, so managed settings win.
- Settings can't unset a variable, but an empty string counts as unset for provider selection: `"CLAUDE_CODE_USE_VERTEX": ""`.
- `--model` and `/model` override `ANTHROPIC_MODEL`, but `CLAUDE_CODE_EFFORT_LEVEL` overrides `--effort` and `/effort`.
- `CLAUDE_CONFIG_DIR`, `CLAUDE_CODE_TMPDIR`, `OTEL_LOG_RAW_API_BODIES`, `BETA_TRACING_ENDPOINT` and `ENABLE_BETA_TRACING_DETAILED` are ignored in project and local settings, as are OpenTelemetry variables that turn on export, set its endpoint or capture content (`CLAUDE_CODE_ENABLE_TELEMETRY`, `OTEL_LOG_*`); a startup notice, `/status` and `claude doctor` list the ones ignored. `CLAUDE_CODE_PROJECT_DIR_NAME` is read only from the launch environment, and `CLAUDE_CODE_RESTRICTED` is ignored in any `env` block.
- **Values:** numeric variables accept `2e3`, `64_000` and `64k` (64000) unless marked plain-digits only, and a duration such as `60s` is ignored, not read as 60; on/off variables take `1`/`true` and `0`/`false`. These turn on when set to *anything*, including `0`, so unset them instead: `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, `DISABLE_TELEMETRY`, `DISABLE_ERROR_REPORTING`, `CLAUDE_CODE_TMUX_TRUECOLOR`, `FALLBACK_FOR_ALL_PRIMARY_MODELS`. `FORCE_HYPERLINK` is numeric: only `0` disables it.

## Authentication

| Variable | Purpose |
|---|---|
| `ANTHROPIC_API_KEY` | API key (`X-Api-Key`); overrides a subscription login (always in `-p`, after one approval interactively) |
| `ANTHROPIC_AUTH_TOKEN` | Custom `Authorization: Bearer` value |
| `CLAUDE_CODE_OAUTH_TOKEN` | claude.ai access token for SDK and automation; from `claude setup-token` |
| `CLAUDE_CODE_OAUTH_REFRESH_TOKEN`, `CLAUDE_CODE_OAUTH_SCOPES` | Browserless `claude auth login`; a refresh token works once, because the exchange replaces it |
| `ANTHROPIC_PROFILE` | Anthropic profile to authenticate with |
| `ANTHROPIC_FEDERATION_RULE_ID`, `ANTHROPIC_ORGANIZATION_ID`, `ANTHROPIC_WORKSPACE_ID` | Workload Identity Federation; set the rule ID together with the organization ID |
| `CLAUDE_CODE_DISABLE_ACCOUNT_DIALOG` | `1` turns off the "This session belongs to another account" dialog and lets `claude -p` continue another account's or API key's session (v2.1.339+) |
| `CLAUDE_CODE_GOOGLE_CREDENTIAL_HOSTS` | Host of your own token service when a Vertex credential file names it and requests are refused; see [[cloud-providers]] (v2.1.341+) |
| `CLAUDE_CODE_FULL_SIGN_IN_LINK` | `1` prints the full login URL, for when a short one shows an error or a script reads values from it (v2.1.330+) |
| `CLAUDE_CODE_API_KEY_HELPER_TTL_MS` | Refresh interval for `apiKeyHelper` credentials |

## Providers, endpoints, gateways

| Variable | Purpose |
|---|---|
| `CLAUDE_CODE_USE_BEDROCK`, `CLAUDE_CODE_USE_VERTEX`, `CLAUDE_CODE_USE_FOUNDRY`, `CLAUDE_CODE_USE_ANTHROPIC_AWS`, `CLAUDE_CODE_USE_MANTLE` | Select Amazon Bedrock, Google Cloud's Agent Platform, Microsoft Foundry, Claude Platform on AWS, or the Bedrock Mantle endpoint |
| `ANTHROPIC_BASE_URL` | Route through a proxy or gateway; a non-first-party host turns off MCP tool search and Remote Control |
| `ANTHROPIC_BEDROCK_BASE_URL`, `ANTHROPIC_BEDROCK_MANTLE_BASE_URL`, `ANTHROPIC_VERTEX_BASE_URL`, `ANTHROPIC_FOUNDRY_BASE_URL`, `ANTHROPIC_AWS_BASE_URL` | Per-provider endpoint overrides |
| `AWS_BEARER_TOKEN_BEDROCK`, `ANTHROPIC_FOUNDRY_API_KEY`, `ANTHROPIC_FOUNDRY_AUTH_TOKEN`, `ANTHROPIC_FOUNDRY_RESOURCE`, `ANTHROPIC_VERTEX_PROJECT_ID`, `ANTHROPIC_AWS_API_KEY`, `ANTHROPIC_AWS_WORKSPACE_ID` | Provider credentials and identifiers |
| `ANTHROPIC_BEDROCK_REGION_PREFIX`, `ANTHROPIC_BEDROCK_SERVICE_TIER` | Bedrock inference-profile prefix; service tier (`default`, `flex`, `priority`) |
| `VERTEX_REGION_CLAUDE_5_OPUS` and other `VERTEX_REGION_*` | Per-model region overrides on Agent Platform |
| `CLAUDE_CODE_SKIP_BEDROCK_AUTH`, `CLAUDE_CODE_SKIP_VERTEX_AUTH`, `CLAUDE_CODE_SKIP_FOUNDRY_AUTH`, `CLAUDE_CODE_SKIP_MANTLE_AUTH`, `CLAUDE_CODE_SKIP_ANTHROPIC_AWS_AUTH` | Skip provider auth when a gateway signs |
| `ANTHROPIC_BETAS`, `ANTHROPIC_CUSTOM_HEADERS`, `CLAUDE_CODE_EXTRA_BODY` | Extra beta headers, `Name: Value` headers, JSON merged into request bodies |
| `CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS` | Strip beta headers and fields a gateway rejects (turns MCP tool search off) |
| `DISABLE_INTERLEAVED_THINKING`, `CLAUDE_CODE_DISABLE_THINKING` | For gateways that reject interleaved thinking or the `thinking` parameter (the latter omits it from main-conversation, subagent and compaction-summary requests; the model may still think) |
| `CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY`, `CLAUDE_CODE_GATEWAY_MODEL_DISCOVERY_TIMEOUT_MS` | Fill `/model` from the gateway's `/v1/models`; discovery timeout (3000) |
| `CLAUDE_CODE_MAX_CONTEXT_TOKENS`, `CLAUDE_CODE_DISABLE_UNKNOWN_MODEL_WINDOW_ENFORCEMENT`, `CLAUDE_CODE_ALWAYS_ENABLE_EFFORT` | For gateway or custom model IDs Claude Code doesn't recognize |
| `CLAUDE_CODE_PROVIDER_MANAGED_BY_HOST` | Set by embedding hosts; settings can't override their provider routing |
| `CLAUDE_CODE_GATEWAY_HINT_HEADERS`, `CLAUDE_GATEWAY_DRAIN_TIMEOUT_MS`, `CLAUDE_GATEWAY_PROXY_IS_EGRESS_BOUNDARY` | `1` sends the gateway routing-hint request headers; Claude apps gateway drain window on `SIGTERM`; hostname-only egress through a forward proxy |
| `CLAUDE_CODE_DISABLE_STRUCTURED_OUTPUTS` | Stop sending structured-output requests (session titles, memory recall, prompt hooks) to a gateway or Mantle deployment that rejects them |
| `CLAUDE_CODE_USE_ANTHROPIC_GOOGLE_CLOUD`, `CLAUDE_CODE_SKIP_ANTHROPIC_GOOGLE_CLOUD_AUTH` | Use Claude Models on Google Cloud (Anthropic managed); skip its Google Cloud auth when a gateway attaches credentials |
| `ANTHROPIC_GOOGLE_CLOUD_PROJECT`, `ANTHROPIC_GOOGLE_CLOUD_LOCATION`, `ANTHROPIC_GOOGLE_CLOUD_WORKSPACE_ID`, `ANTHROPIC_GOOGLE_CLOUD_BASE_URL` | Project ID; location (default `global`); workspace ID (required unless `ANTHROPIC_GOOGLE_CLOUD_BASE_URL` is set, v2.1.307+); endpoint override |
| `CLAUDE_CODE_DISABLE_MODEL_ACCESS_FALLBACK`, `CLAUDE_CODE_SKIP_MODEL_ACCESS_MEMORY` | Bedrock and Agent Platform: fail at once instead of switching to an older model when access to the session's model is lost mid-session; stop remembering inaccessible models between launches (remembered up to a day) |
| `CLAUDE_CODE_DISABLE_REFUSAL_FALLBACK` | Turn off the automatic model switch when a safety classifier flags a request (the `switchModelsOnFlag` behavior) |

Setup: [[cloud-providers]], [[llm-gateways]].

## Network, timeouts, retries

| Variable | Purpose |
|---|---|
| `HTTPS_PROXY`, `HTTP_PROXY`, `NO_PROXY`, `CLAUDE_CODE_PROXY_RESOLVES_HOSTS` | Proxy settings |
| `CLAUDE_CODE_CERT_STORE`, `CLAUDE_CODE_CLIENT_CERT`, `CLAUDE_CODE_CLIENT_KEY`, `CLAUDE_CODE_CLIENT_KEY_PASSPHRASE` | CA sources (`bundled,system`); mTLS |
| `API_TIMEOUT_MS` | Per-request timeout, default 600000 (10 min) |
| `CLAUDE_STREAM_IDLE_TIMEOUT_MS`, `CLAUDE_BYTE_STREAM_IDLE_TIMEOUT_MS`, `CLAUDE_STREAM_FIRST_BYTE_TIMEOUT_MS`, `API_FORCE_IDLE_TIMEOUT` | Streaming stall timers (idle minimum 300000) |
| `CLAUDE_ENABLE_STREAM_WATCHDOG`, `CLAUDE_ENABLE_BYTE_WATCHDOG` | Force the stream watchdogs on (`1`) or off (`0`) |
| `CLAUDE_CODE_MAX_RETRIES` | Retry count, default 10 |
| `CLAUDE_CODE_RETRY_WATCHDOG` | Unattended runs: keep retrying `429`/`529` capacity errors past `CLAUDE_CODE_MAX_RETRIES`; spend limits and exhausted usage credits can end the retries |
| `CLAUDE_CODE_DISABLE_POWERSHELL_PARSER_OVERLAP` | `1` stops a slow PowerShell parser before its retry starts, so the two don't run together (v2.1.333+) |
| `CLAUDE_CODE_DISABLE_PROXY_SCHEME_REPAIR`, `CLAUDE_CODE_DISABLE_RESPONSE_COMPRESSION` | `1` stops at startup on a plain `host:port` in `HTTPS_PROXY` even with no terminal (v2.1.327+); `1` requests uncompressed model responses when a proxy leaves compressed ones unfinished (v2.1.331+); both ignored in project and local settings |
| `CLAUDE_CODE_RETRY_WATCHDOG_MAX_WAIT_MS` | Cap how long unattended retry mode waits out `429` and `529` errors |
| `CLAUDE_CODE_RETRY_WATCHDOG_USAGE_LIMIT_RECHECK_MS` | With the retry watchdog, minimum interval between checks whether a claude.ai session or weekly usage limit has already lifted; `60000` to `10800000`, otherwise no checks (v2.1.305+) |
| `CLAUDE_CODE_OVERLOADED_RETRY_BASE_DELAY_MS`, `CLAUDE_CODE_OVERLOADED_RETRY_MAX_DELAY_MS` | Longer base and maximum backoff delay when retrying an overloaded (`529`) request |
| `CLAUDE_CODE_NONSTREAMING_TIMEOUT_RETRIES` | Cap re-sends of a non-streaming fallback request that timed out |
| `CLAUDE_CODE_DISABLE_NONSTREAMING_FALLBACK` | No non-streaming fallback (proxies that duplicate tool calls) |
| `CLAUDE_CODE_DISABLE_REPLAYED_THINKING_PROBE` | `1` turns off the two retries (unchanged, then without earlier thinking blocks) after an unrecognized `400` or `422` on connections other than the Claude API (v2.1.334+) |
| `CLAUDE_CODE_DISABLE_STREAM_DAMAGE_CHECK` | `1` turns off the check that fails a streamed response when an event name is damaged or missing; a tool call can then run on incomplete input (v2.1.337+) |

## Models, effort, thinking

| Variable | Purpose |
|---|---|
| `ANTHROPIC_MODEL`, `ANTHROPIC_DEFAULT_MODEL` | Model to use (read before the `model` setting); model new sessions start on |
| `ANTHROPIC_DEFAULT_OPUS_MODEL`, `ANTHROPIC_DEFAULT_SONNET_MODEL`, `ANTHROPIC_DEFAULT_HAIKU_MODEL`, `ANTHROPIC_DEFAULT_FABLE_MODEL` | What each alias resolves to (Haiku also runs background work); each has `_NAME`, `_DESCRIPTION`, `_SUPPORTED_CAPABILITIES` variants |
| `ANTHROPIC_CUSTOM_MODEL_OPTION` | Add a custom `/model` entry (same variants) |
| `CLAUDE_CODE_SUBAGENT_MODEL`, `CLAUDE_CODE_SUBAGENT_MODEL_FORCE` | Default model for subagents, teammates and workflow agents; `_FORCE=1` imposes it |
| `CLAUDE_CODE_WORKFLOW_SUBAGENT_MODEL` | Run every workflow agent on one model while other subagents keep theirs |
| `CLAUDE_CODE_EFFORT_LEVEL` | `low` to `max` or `auto`; beats `--effort`, `/effort` and settings, subject to `maxEffortLevel` |
| `MAX_THINKING_TOKENS`, `CLAUDE_CODE_DISABLE_ADAPTIVE_THINKING` | Fixed thinking budget (`0` disables thinking except on Opus 5.5 and Fable); use it on Opus 4.6 and Sonnet 4.6 |
| `CLAUDE_CODE_MAX_OUTPUT_TOKENS` | Max output tokens; a value above the model's cap is lowered to it |
| `CLAUDE_CODE_DISABLE_1M_CONTEXT` | 200K window only |
| `CLAUDE_CODE_DISABLE_FAST_MODE`, `CLAUDE_CODE_SKIP_FAST_MODE_NETWORK_ERRORS`, `CLAUDE_CODE_SKIP_FAST_MODE_ORG_CHECK` | Fast mode off; proxy workarounds |
| `CLAUDE_CODE_DISABLE_ADVISOR_TOOL` | Disable the advisor tool (`--advisor` is then ignored) |
| `CLAUDE_CODE_DISABLE_ULTRATHINK` | Turn the `ultrathink` keyword off (v2.1.316+) |
| `CLAUDE_CODE_SUBAGENT_EFFORT` | Default effort (`low` to `max`) for subagents and workflow agents; not forks, forked skills or teammates (v2.1.315+) |
| `CLAUDE_CODE_MODEL_CATALOG` | `off` stops Bedrock, Mantle, Vertex and Foundry from loading model settings from a signed file on downloads.claude.ai |
| `FALLBACK_FOR_ALL_PRIMARY_MODELS` | Stop retrying repeated overloads on every model when no fallback is configured |

`ANTHROPIC_SMALL_FAST_MODEL` is deprecated; use `ANTHROPIC_DEFAULT_HAIKU_MODEL`. See [[models-and-effort]].

## Context, compaction, caching, memory

| Variable | Purpose |
|---|---|
| `DISABLE_AUTO_COMPACT`, `DISABLE_COMPACT` | Turn off auto-compaction (`/compact` still works), or all compaction, including `/compact` and the rewind menu's summarize options |
| `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | Auto-compact window, a token count of 100000 or more (`200k` suffix from v2.1.304); beats `/autocompact` |
| `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` | Percentage (1-100) of the auto-compact window at which compaction triggers: lower values compact earlier, higher ones stop at the default threshold; on native 1M models outside cloud sessions it makes the default window 1M |
| `DISABLE_PROMPT_CACHING` | Disable caching for all models; per-family variants end in `_OPUS`, `_SONNET`, `_HAIKU`, `_FABLE` |
| `ENABLE_PROMPT_CACHING_1H`, `CLAUDE_CODE_PROMPT_CACHE_TTL`, `CLAUDE_CODE_SUBAGENT_PROMPT_CACHE_TTL`, `FORCE_PROMPT_CACHING_5M` | Cache TTL choice (`5m` or `1h`); `FORCE_PROMPT_CACHING_5M` wins |
| `CLAUDE_CODE_DISABLE_CLAUDE_MDS`, `CLAUDE_CODE_DISABLE_AUTO_MEMORY`, `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD` | Skip CLAUDE.md files; toggle auto memory; load memory files from `--add-dir` directories |
| `CLAUDE_CODE_DISABLE_GIT_INSTRUCTIONS`, `CLAUDE_CODE_SIMPLE_SYSTEM_PROMPT` | Drop built-in git instructions; shorter system prompt |
| `CLAUDE_CODE_IDLE_COMPACT_MIN_TOKENS` | Context size at which idle compaction applies, default `200000`, floor `100000` (v2.1.290+); turn idle compaction off with the `idleCompaction` setting |
| `CLAUDE_CODE_TRANSCRIPT_LOCAL_GC` | `1` trims a long `-p` or SDK session's transcript file after each compaction once it passes 5 MB; set in the launch environment, not a settings `env` block |
| `CLAUDE_CODE_WARN_DISK_FREE_GIB`, `CLAUDE_CODE_WARN_MEMORY_FREE_GIB` | Whole GiB below which a system reminder warns Claude of low disk space or (Linux/WSL) low memory; off when unset or `0`; set in the launch environment |
| `CLAUDE_CODE_GZIP_REQUEST_BODIES` | `0` turns off gzip of API, telemetry and artifact-publish request bodies sent to `api.anthropic.com` (skipped already behind a proxy, client certificate or `NODE_EXTRA_CA_CERTS`) |
| `CLAUDE_CODE_FILE_READ_MAX_OUTPUT_TOKENS`, `CLAUDE_CODE_DISABLE_ATTACHMENTS` | Larger file reads; send `@` mentions as plain text (a repository's settings files can't set the second) |

## Tools and shell

| Variable | Purpose |
|---|---|
| `BASH_DEFAULT_TIMEOUT_MS`, `BASH_MAX_TIMEOUT_MS`, `BASH_MAX_OUTPUT_LENGTH`, `CLAUDE_CODE_BASH_EDIT_DIFF` | Bash timeout default 120000, ceiling 600000; output read back into a result, default 30000, max 150000; diff of a command's file changes ([[hooks]]) |
| `CLAUDE_BASH_MAINTAIN_PROJECT_WORKING_DIR`, `CLAUDE_ENV_FILE` | Return to the project directory after each command; script sourced before each Bash command (virtualenv, conda) |
| `CLAUDE_CODE_SHELL`, `CLAUDE_CODE_SHELL_PREFIX` | Shell binary (`bash` or `zsh`); wrapper command for auditing |
| `CLAUDE_CODE_TOOL_MEMORY_LIMIT`, `CLAUDE_CODE_TOOL_MEMORY_CGROUP_EXCLUDE` | Linux/WSL memory cap for tool commands, e.g. `4G` |
| `CLAUDE_CODE_USE_POWERSHELL_TOOL`, `CLAUDE_CODE_POWERSHELL_RESPECT_EXECUTION_POLICY`, `CLAUDE_CODE_GIT_BASH_PATH`, `CLAUDE_CODE_DISABLE_WINDOWS_SHELL_LAUNCHER` | PowerShell tool and Windows shell setup |
| `CLAUDE_CODE_GLOB_HIDDEN`, `CLAUDE_CODE_GLOB_NO_IGNORE`, `CLAUDE_CODE_GLOB_TIMEOUT_SECONDS` | Glob dotfiles, `.gitignore`, timeout |
| `USE_BUILTIN_RIPGREP` | `0` uses system `rg` |
| `CLAUDE_CODE_WEBFETCH_CACHE_TTL_MS`, `CLAUDE_CODE_WEBFETCH_DEADLINE_MS`, `CLAUDE_CODE_MAX_WEB_SEARCHES_PER_SESSION` | WebFetch cache (900000) and download deadline (300000); WebSearch cap, default 200 |
| `CLAUDE_CODE_DISABLE_WEB_FETCH` | Turn off the WebFetch tool |
| `CLAUDE_CODE_WEBFETCH_SILENCE_MS` | Milliseconds WebFetch waits with no data before the fetch fails; `0` turns the limit off, though a fetch can still time out after 60 seconds with no data; default 30000 from v2.1.336 (v2.1.333+) |
| `CLAUDE_CODE_WEB_SEARCH_REFILLS_PER_HOUR` | Interactive WebSearch budget refill rate (default 100 an hour); `0` turns refilling off |
| `CLAUDE_CODE_ENABLE_TODO_TOOLS`, `CLAUDE_CODE_ENABLE_TASKS`, `CLAUDE_CODE_TASK_LIST_ID` | Task-tracking tools on every model; `0` selects `TodoWrite`; shared task list |
| `CLAUDE_CODE_DISABLE_SUBSTITUTION_RM_PROMPT`, `CLAUDE_CODE_DISABLE_DANGEROUS_RM_TIMEOUT` | Skip the `rm -rf "$(...)"` prompt; stop the dangerous-`rm` prompt auto-denying after 2 minutes |
| `CLAUDE_CODE_DISABLE_INLINE_SHELL_RM_PROMPT`, `CLAUDE_CODE_STRICT_INLINE_SHELL_RM_PROMPT`, `CLAUDE_CODE_DISABLE_MOUNTED_DRIVE_RM_PROMPT`, `CLAUDE_CODE_DISABLE_POWERSHELL_CMD_RM_DENY`, `CLAUDE_CODE_EVEN_MORE_DANGEROUSLY_SKIP_PERMISSIONS` | Critical-path removal checks: stop reading `bash -c` scripts (v2.1.288+); `1` prompts even for an `rm` built at run time in a script it can't read; turn off the mounted-drive prompt (v2.1.304+); turn off the PowerShell `rd`/`rmdir`/`del`/`erase` system-path denial (v2.1.283+); no prompt for dangerous `rm` in `bypassPermissions` (v2.1.311+). All are ignored in a settings `env` block ([[permissions-and-modes]]) |
| `CLAUDE_CODE_DISABLE_FILE_MENTIONS` | `1` stops `@` mentions expanding; Claude gets the paths and reads them with its file tools |
| `CLAUDE_CODE_ENABLE_CFC` | `1` starts a CLI session with Chrome integration on, `0` off; beats `claudeInChromeDefaultEnabled`, loses to `--chrome` and `--no-chrome` |
| `CLAUDE_CODE_DISABLE_ULTRAREVIEW_TRUST_CHECK` | `claude ultrareview` doesn't exit with `Workspace not trusted` when run without a terminal or with `CI=true`; from v2.1.314 also skips the trust check in `/ultrareview` and `/code-review ultra`; set in the launch environment |
| `CLAUDE_CODE_DISABLE_SHELL_HEAD_START`, `CLAUDE_CODE_DISABLE_DEFERRED_TOOL_RESUME` | `1` turns off running shell startup files while Claude writes the first Bash command (v2.1.327+; on Windows it also turns off PowerShell's early start); `1` skips a deferred tool call on resume or continue with `-p` (v2.1.328+; ignored in a settings `env` block) |
| `CLAUDE_CODE_DISABLE_SHIP` | `1` turns off `/ship` and `/steward` (v2.1.331+) |
| `CLAUDE_CODE_FORCE_TERMINAL_IMAGES` | Draw mod `Image` elements as pictures on kitty-graphics terminals that still show the `alt` text |
| `CLAUDE_CODE_AUTOMOUNT_ROOTS` | Automount roots (`:` or `;` separated absolute paths) skipped when looking above the working directory for `CLAUDE.md`, skills and `.mcp.json` (v2.1.323+) |
| `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB`, `CLAUDE_CODE_SCRIPT_CAPS` | Strip credentials and config-directory pointers from subprocesses; per-script call caps |
| `CLAUDE_CODE_PERFORCE_MODE`, `CLAUDE_CODE_DISABLE_FILE_CHECKPOINTING`, `CLAUDE_CODE_TMPDIR` | Perforce write protection; no checkpoints; temp directory |

Tool behavior: [[tools-reference]].

## Subagents, background work, automation

| Variable | Purpose |
|---|---|
| `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`, `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` | Concurrency (default at least 20) and nesting depth (default 3) |
| `CLAUDE_CODE_FORK_SUBAGENT` | Fork mode, on by default; `0` turns it off, for example to let Claude wait for a subagent |
| `CLAUDE_CODE_SUBAGENT_HISTORY` | `0` hides the "Earlier in this session" row in `/tasks`, which lists ended subagents |
| `CLAUDE_CODE_DISABLE_EXPLORE_PLAN_AGENTS`, `CLAUDE_AGENT_SDK_DISABLE_BUILTIN_AGENTS` | Remove built-in subagents |
| `CLAUDE_AUTO_BACKGROUND_TASKS`, `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS`, `CLAUDE_ASYNC_AGENT_STALL_TIMEOUT_MS` | Auto-backgrounding on/off; subagent stall timeout |
| `CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS` | Enable agent teams |
| `CLAUDE_CODE_DISABLE_WORKFLOWS`, `CLAUDE_CODE_DISABLE_AGENT_VIEW`, `CLAUDE_CODE_DISABLE_CRON` | Turn off workflows, agent view and background agents, scheduled tasks |
| `CLAUDE_CODE_WORKFLOW_MAX_CONCURRENT_AGENTS` | Agents one workflow run executes at once, 1–256 (default up to 16) |
| `CLAUDE_CODE_DISABLE_BG_EXIT_HANDOFF` | Stop in-flight work instead of carrying it into background sessions |
| `CLAUDE_CODE_GOAL_CHECKIN_MINUTES`, `CLAUDE_CODE_STOP_HOOK_BLOCK_CAP`, `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS` | `/goal` check-in interval (30); consecutive Stop-hook blocks (8); SessionEnd hook budget ([[hooks]]) |
| `CLAUDE_CODE_AUTO_MODE_SERVER` | `0` opts out of the server-side auto-mode classifier ([[permissions-and-modes]]) |
| `CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES` | `1` stops the requests that write subagents' progress summaries (`query_source` `agent_summary`); overrides the SDK `agentProgressSummaries` option, so `task_progress` events lack `summary` (v2.1.318+) |
| `CLAUDE_CODE_CUSTOM_HEADERS_HELPER_TTL_MS` | Milliseconds between refreshes of the headers from `customHeadersHelper`; default 300000 (v2.1.341+) |
| `CLAUDE_CODE_AUTO_MODE_MODEL` | Model for auto-mode classifier requests, as a full model ID (v2.1.302+) |
| `CLAUDE_CODE_WORKER_CHECKIN_SCHEDULE` | With `CLAUDE_AUTO_BACKGROUND_TASKS=1`, comma-separated waits in seconds (1 to 86400) before each reminder to check running background subagents; the last repeats |
| `CLAUDE_CODE_DROP_UNAVAILABLE_DEFERRED_TOOL`, `CLAUDE_CODE_EMIT_SESSION_STATE_EVENTS`, `CLAUDE_CODE_RESUME_SHOWS_CUT_OFF_CALLS` | `-p` resume drops a deferred tool call whose tool is gone; `session_state_changed` messages in the stream; keep interrupted calls, marked cut off, in a continued turn |
| `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE` | `1` turns on experimental Code Mode, `0` blocks it (also from managed settings); see [[tools-reference]] |
| `CLAUDE_CODE_DISABLE_AUTH_REFRESH_LOCK`, `CLAUDE_CODE_DISABLE_BG_STABLE_PATH` | Run `gcpAuthRefresh` or `awsAuthRefresh` in every process instead of waiting on one; macOS: run background-session hosts from the installed binary rather than `ClaudeCode.app` (set in user, managed or MDM `env`) |
| `CLAUDE_CODE_MAX_TURNS`, `MAX_STRUCTURED_OUTPUT_RETRIES`, `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS`, `CLAUDE_CODE_BG_TASKS_REPORT_RUNNING` | Turn cap; `--json-schema` attempts (5); `-p` wait for background tasks; running status past turn end ([[worktrees-and-background-work]]) |
| `CLAUDE_CODE_RESUME_INTERRUPTED_TURN`, `CLAUDE_CODE_RESUME_PROMPT`, `CLAUDE_CODE_EXIT_AFTER_STOP_DELAY`, `CLAUDE_CODE_STARTUP_FAILURE_RESULTS` | SDK resume and exit behavior; startup-refusal result messages ([[agent-sdk]]) |
| `CLAUDE_CODE_SKIP_PROMPT_HISTORY`, `CLAUDE_CODE_SIMPLE`, `CLAUDE_CODE_SAFE_MODE`, `CLAUDE_CODE_RESTRICTED` | No transcripts; bare, safe, restricted modes |

## MCP, plugins, skills

| Variable | Purpose |
|---|---|
| `MCP_TIMEOUT`, `MCP_TOOL_TIMEOUT`, `CLAUDE_CODE_MCP_TOOL_IDLE_TIMEOUT`, `MAX_MCP_OUTPUT_TOKENS` | Server startup (30000), tool execution, idle abort; tool response cap, default 25000 |
| `ENABLE_TOOL_SEARCH` | Deferral: unset defers all MCP tools; `auto`, `auto:N`, `true`, `false` |
| `MCP_CONNECTION_NONBLOCKING`, `MCP_CONNECT_TIMEOUT_MS`, `MCP_SERVER_CONNECTION_BATCH_SIZE`, `MCP_REMOTE_SERVER_CONNECTION_BATCH_SIZE`, `CLAUDE_CODE_MCP_STARTUP_WAIT_MS` | Startup connection behavior, including how long a non-interactive first turn waits for connecting servers |
| `ENABLE_CLAUDEAI_MCP_SERVERS`, `CLAUDE_CODE_MCP_ALLOWLIST_ENV`, `CLAUDE_CODE_MCP_AUTO_BACKGROUND_MS` | claude.ai connectors; minimal stdio env; background long calls |
| `MCP_CLIENT_SECRET`, `MCP_OAUTH_CALLBACK_PORT`, `MCP_DISCOVERY_CACHE` | OAuth and discovery cache |
| `MCP_SDK_GENERATION`, `MCP_PROTOCOL_NEGOTIATION` | Opt out of the v2 MCP client; `MCP_PROTOCOL_NEGOTIATION=legacy` opts out of protocol 2026-07-28 negotiation, which stdio and claude.ai connectors use by default ([[mcp]]) |
| `CLAUDE_CODE_MCP_STARTUP_WAIT_MS` | How long a non-interactive first turn waits for connecting servers |
| `CLAUDE_CODE_MAX_MCP_DESCRIPTION_LENGTH` | Cap on MCP tool descriptions and server instructions, default 2,048 characters |
| `CLAUDE_CODE_DISABLE_MCP_TASK_BACKGROUND`, `CLAUDE_CODE_DISABLE_MCP_TASKS` | Wait for an MCP task's result in interactive terminal sessions; turn MCP tasks off |
| `CLAUDE_CODE_CONFIG_LOCK_WAIT_MS` | How long `claude mcp add` and removal of `user` or `local` servers keep trying for the `~/.claude.json` lock (default wait about 10 to 20 seconds; v2.1.318+) |
| `CLAUDE_CODE_PLUGIN_CACHE_DIR`, `CLAUDE_CODE_PLUGIN_SEED_DIR`, `CLAUDE_CODE_PLUGIN_GIT_TIMEOUT_MS`, `CLAUDE_CODE_PLUGIN_PREFER_HTTPS`, `CLAUDE_CODE_PLUGIN_KEEP_MARKETPLACE_ON_FAILURE` | Plugin storage, container seeding, git behavior |
| `CLAUDE_CODE_SYNC_PLUGIN_INSTALL`, `FORCE_AUTOUPDATE_PLUGINS`, `CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL` | Plugin install and update behavior |
| `CLAUDE_CODE_PLUGIN_DIRS` | Absolute plugin paths (`:`-separated, `;` on Windows) loaded like `--plugin-dir` |
| `CLAUDE_CODE_PLUGIN_DIR_WATCH` | `1` reloads mods in `--plugin-dir` directories when their code changes as skills-directory mods do; `0` turns reloading off everywhere (v2.1.287+) |
| `CLAUDE_CODE_DISABLE_BUNDLED_SKILLS`, `CLAUDE_CODE_DISABLE_POLICY_SKILLS`, `CLAUDE_CODE_SYNC_SKILLS`, `SLASH_COMMAND_TOOL_CHAR_BUDGET` | Bundled and managed skills; claude.ai skill sync in `-p`; skill listing budget |

## Privacy, updates, telemetry

| Variable | Purpose |
|---|---|
| `DISABLE_TELEMETRY`, `DO_NOT_TRACK`, `DISABLE_ERROR_REPORTING`, `DISABLE_GROWTHBOOK` | Opt out of telemetry, error reporting, feature-flag fetching |
| `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` | Block auto-updates, telemetry, `/feedback` and other non-essential calls |
| `DISABLE_AUTOUPDATER`, `DISABLE_UPDATES`, `CLAUDE_CODE_PACKAGE_MANAGER_AUTO_UPDATE` | Background updates off; all updates off; let Homebrew or WinGet upgrade |
| `DISABLE_DOCTOR_COMMAND`, `DISABLE_FEEDBACK_COMMAND`, `DISABLE_LOGIN_COMMAND`, `DISABLE_LOGOUT_COMMAND`, `DISABLE_UPGRADE_COMMAND`, `DISABLE_EXTRA_USAGE_COMMAND`, `DISABLE_INSTALL_GITHUB_APP_COMMAND` | Hide commands |
| `CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY`, `CLAUDE_CODE_SEND_FEEDBACK`, `DISABLE_COST_WARNINGS`, `DISABLE_INSTALLATION_CHECKS` | Surveys, Claude-drafted feedback, warnings |
| `CLAUDE_CODE_DISABLE_ARTIFACT`, `CLAUDE_CODE_ARTIFACT_AUTO_OPEN`, `CLAUDE_CODE_ARTIFACT_COMMENTS` | Artifact tool, browser auto-open; `_COMMENTS=0` stops the `Artifact` tool reading and replying to comments |
| `CLAUDE_CODE_ARTIFACT_PUBLISH_EDITS` | `0` stops Claude applying small changes to an artifact's local file while publishing (v2.1.300+) |
| `CLAUDE_CODE_DISABLE_FEATURE_FLAGS` | `1` turns off feature-flag fetching (v2.1.319+); telemetry stays on unless `DISABLE_TELEMETRY` is also set |
| `CLAUDE_CODE_ENABLE_SHARE_BUNDLE` | `1` makes `/share` save its report and the whole transcript to `~/.claude/feedback-bundles/` instead of sending the report to Anthropic |
| `CLAUDE_CODE_ATTRIBUTION_PROJECT` | Name (UUID or ID) of the claude.ai Project your usage is reported under; set in the launch environment; beats the `attributionProject` setting (v2.1.305+) |
| `CLAUDE_CODE_ATTRIBUTION_HEADER`, `CLAUDE_GATEWAY_LOG_FORMAT` | `0` removes the attribution block in sessions behind a Claude apps gateway; `json` makes gateway log lines JSON |
| `CLAUDE_CODE_ENABLE_TELEMETRY`; `OTEL_LOG_USER_PROMPTS`, `OTEL_LOG_ASSISTANT_RESPONSES`, `OTEL_LOG_TOOL_DETAILS`, `OTEL_LOG_TOOL_CONTENT`, `OTEL_LOG_RAW_API_BODIES` | Turn on OpenTelemetry export; opt content into it (redacted by default) |
| `OTEL_RESOURCE_INCLUDE_HOST` | `1` adds `host.name` and `host.id` to OpenTelemetry resource attributes; ignored in project and local settings (v2.1.326+) |
| `OTEL_LOG_MANAGED_SETTINGS`; `OTEL_METRICS_INCLUDE_SESSION_ID`, `OTEL_METRICS_INCLUDE_ACCOUNT_UUID`, `OTEL_METRICS_INCLUDE_VERSION`, `OTEL_METRICS_INCLUDE_REPOSITORY` | Redacted managed settings and their digests on the managed-settings OTel event; metric attributes |
| `CLAUDE_CODE_OTEL_CONTENT_MAX_LENGTH`, `CLAUDE_CODE_OTEL_SHUTDOWN_TIMEOUT_MS`, `CLAUDE_CODE_OTEL_DIAG_STDERR`, `CLAUDE_CODE_PROPAGATE_TRACEPARENT` | Exporter tuning and trace propagation |

Standard exporter variables such as `OTEL_EXPORTER_OTLP_ENDPOINT` also work. `DISABLE_GROWTHBOOK`, `DISABLE_TELEMETRY`, `DO_NOT_TRACK` and `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` each turn off feature-flag fetching, which removes Remote Control, the advisor, `/skill-doctor`, `claude import`, `/ship` and `/steward` (except v2.1.331+ on a third-party provider or gateway session), `/claude-approvals`, auto mode as the default start mode, `AGENTS.md` as project instructions, claude.ai skill and plugin sync (still available from v2.1.341 when only `DISABLE_TELEMETRY` or `DO_NOT_TRACK` turned fetching off), `claude --cloud` uploading a local repository (`CCR_FORCE_BUNDLE`), `/eval-builder`, channels, saving an auto-compact window for cloud sessions, messaging to other machines and Claude-drafted feedback. A session the VS Code extension starts while VS Code's telemetry setting is off skips the fetch too. Third-party providers and Claude apps gateway sessions skip the fetch too. See [[data-and-privacy]], [[enterprise-admin]].

## Terminal and display

| Variable | Purpose |
|---|---|
| `CLAUDE_CODE_NO_FLICKER`, `CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN` | Fullscreen renderer on; classic renderer |
| `CLAUDE_CODE_DISABLE_MOUSE`, `CLAUDE_CODE_DISABLE_MOUSE_CLICKS`, `CLAUDE_CODE_SCROLL_SPEED` | Mouse handling and wheel speed in fullscreen |
| `CLAUDE_CODE_DISABLE_VIRTUAL_SCROLL`, `CLAUDE_CODE_ALT_SCREEN_FULL_REPAINT` | Fullscreen rendering fixes |
| `CLAUDE_AX_SCREEN_READER`, `CLAUDE_CODE_ACCESSIBILITY`, `CLAUDE_CODE_NATIVE_CURSOR` | Screen-reader output, magnifier-friendly cursor |
| `CLAUDE_CODE_SYNTAX_HIGHLIGHT`, `CLAUDE_CODE_TMUX_TRUECOLOR`, `FORCE_HYPERLINK`, `CLAUDE_CODE_FORCE_SYNC_OUTPUT` | Colors, hyperlinks, synchronized output |
| `CLAUDE_CODE_NONBLOCKING_STDOUT`, `CLAUDE_CODE_DISABLE_TERMINAL_TITLE`, `CLAUDE_CODE_HIDE_CWD`, `IS_DEMO` | Stalled-terminal protection, title, hide path, demo mode (`1`: hides email and organization, skips onboarding) |
| `CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION`, `CLAUDE_CODE_ENABLE_AWAY_SUMMARY` | Suggestions, recap |
| `CLAUDE_CODE_AUTO_CONNECT_IDE`, `CLAUDE_CODE_IDE_SKIP_AUTO_INSTALL` | IDE connection and extension install |
| `CLAUDE_CODE_RESUME_HINT_COMMAND`, `CLAUDE_CODE_YOU_SHOULD_KNOW_DEBUG`, `CLAUDE_CODE_LOOP_KEEPALIVE` | Wrapper name printed in the exit resume hint (v2.1.323+); show the last three "You should know" checks above the prompt; `1` runs one extra iteration of an interactive self-paced `/loop` when its second or later iteration ends with nothing scheduled |

## Debugging and config location

| Variable | Purpose |
|---|---|
| `DEBUG` | `1`, `true`, `yes` or `on` enables debug mode; log at `~/.claude/debug/<session-id>.txt` |
| `CLAUDE_CODE_DEBUG_LOGS_DIR` | Debug log *file* path; needs debug mode enabled separately |
| `CLAUDE_CODE_DEBUG_LOG_LEVEL` | `verbose`, `debug` (default), `info`, `warn`, `error` |
| `CLAUDE_CONFIG_DIR` | Config directory, default `~/.claude` |
| `CLAUDE_CODE_PROJECT_DIR_NAME` | With `CLAUDE_CONFIG_DIR`, choose the `projects/` directory name |
| `BUN_INSPECT`, `BUN_OPTIONS` | Ignored (most `BUN_OPTIONS` flags) by the compiled binaries; see [[install-and-setup]] |

## Set by Claude Code

Read these from scripts, hooks and tools; don't set them.

| Variable | Value |
|---|---|
| `CLAUDECODE`, `CLAUDE_CODE_CHILD_SESSION` | `1` in spawned subprocesses |
| `CLAUDE_CODE_SESSION_ID`, `CLAUDE_PID`, `CLAUDE_EFFORT` | Session ID, Claude Code's PID, effort level in effect |
| `CLAUDE_JOB_DIR` | Background session's `~/.claude/jobs/<id>` directory |
| `CLAUDE_CODE_REMOTE`, `CLAUDE_CODE_REMOTE_SESSION_ID`, `CLAUDE_CODE_BRIDGE_SESSION_ID` | Cloud session marker and IDs; Remote Control session ID |
| `CLAUDE_CODE_MESSAGING_SOCKET`, `CLAUDE_CODE_MESSAGING_TOKEN` | Cross-session messaging inbox and token |
