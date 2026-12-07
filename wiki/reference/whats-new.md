---
title: What's New in 2026
type: reference
tldr: "2026 timeline of current features"
sources:
  - raw/docs/official/whats-new__index.md
  - raw/docs/official/whats-new__2026-w37.md
  - raw/docs/official/changelog.md
  - raw/docs/changelog-2.1.271-to-2.1.272.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/official/commands.md
  - raw/docs/official/model-config.md
  - raw/docs/official/fast-mode.md
  - raw/docs/official/output-styles.md
  - raw/docs/official/keybindings.md
  - raw/docs/official/settings-reference.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.326-to-2.1.332.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
related: ["[[overview]]", "[[glossary]]", "[[models-and-effort]]", "[[cli-reference]]", "[[troubleshooting]]"]
created: 2026-09-15
updated: 2026-12-07
confidence: high
last_verified: 2026-12-07
aliases: [claude-code-release-timeline, new-features-2026, weekly-digest, feature-history]
valid_until: 2027-03-15
---

# What's New in 2026

Current features by the month they landed, newest first; each line links the page that owns the detail.

## Releases 2.1.333 to 2.1.337

- `/access` lists the verification programs your claude.ai account is in, such as the Cyber Verification Program, and `/claude-api harness-audit` finds agent harness code written for older models and proposes fixes as a diff — [[slash-commands]]
- `/model` shows a search box when the list has more than 25 models, and `/config` has an Auto-compact window row that sets the size `/autocompact` sets — [[models-and-effort]], [[context-window]]
- `/desktop` and `claude --desktop` work on Linux desktops and on Windows Arm computers — [[desktop-app]]
- `claude mcp add --web` adds a remote MCP server as a claude.ai connector on paid plans — [[mcp]]
- `/plugin install <git address>` installs a plugin from a `git@`, `https://` or `owner/repo` address, and `claude plugin list --json` reports `requiredByOrganization` — [[plugins]]
- An `Interrupt` hook event fires when a turn is interrupted, and hooks receive `built_in` in MCP server details — [[hooks]]
- Hooks, a status line and a base URL for Bedrock, Mantle, Agent Platform and Foundry connections apply from organizations managed in Anthropic's Enterprise Admin Console; the `allowedAdminConsoleOrgUUIDs` managed setting applies such an organization's settings after sign-in and, unlike `forceLoginOrgUUID`, still allows API keys and tokens — [[enterprise-admin]]
- `disableWindowsBashCommandSplit` managed setting turns off the split of long Windows Bash commands — [[settings]]
- `claude -p` and SDK runs end with `is_error: true` and exit 1 when auto mode could not check an action; `CLAUDE_CODE_DISABLE_UNCHECKED_ACTIONS_ERROR=1` opts out — [[permissions-and-modes]]
- Auto-compact's per-model auto setting is near 400K on most current 1M models, `-p` and SDK runs too — [[context-window]]
- `CLAUDE_CODE_WEBFETCH_SILENCE_MS` limits how long WebFetch waits with no data (30 seconds by default), and `BASH_DEFAULT_BACKGROUND_TIMEOUT_MS` lengthens the default limit of background shell commands in Agent SDK and cloud sessions — [[environment-variables]], [[tools-reference]]
- `CLAUDE_CODE_RETRY_WATCHDOG_MAX_SUBAGENT_MODEL_LIMIT_WAIT_MS` lets unattended retry mode end a subagent's wait at some usage limits — [[environment-variables]]
- `/code-review` follows REVIEW.md files, including folder-level ones — [[ci-cd-and-code-review]]
- Fast mode on the Anthropic API covers Fable 5.2, Opus 5.5 and Opus 5; requests on Opus 4.8 fail while it is on — [[models-and-effort]]
- VS Code adds the `claudeCode.newLook` panel setting and `claudeCode.openSessionsInActiveGroup` — [[ide-integrations]]
- Claude can stop one agent of a running workflow while the others continue — [[workflows]]
- A running skill offers "Run in background" in Desktop, cloud and Remote Control sessions — [[skills]]
- `claude plugin validate` lists a plugin's `Runs` and warns about files in `bin/`; plugins installed in another terminal load without `/reload-plugins`; the mods API adds session, streaming and compare-and-set calls — [[plugins]]
- `/mcp enable` and `/mcp disable` with no name open the MCP screen; `allowedMcpServers` no longer blocks the Artifacts server — [[mcp]]
- Computer use approvals on macOS end after 2 hours idle and 24 hours at most — [[chrome-and-computer-use]]
- `claude gateway --check config`, `spend_limit_reached` on the spend-limit 429, and `cacheWrite5m`/`cacheWrite1h` pricing keys — [[llm-gateways]]
- Cloud scheduled tasks can run once or on a cron schedule, and Owners can limit linked GitHub organizations — [[routines-and-scheduling]], [[claude-code-on-the-web]]
- Artifact asset uploads accept files up to 32 MiB — [[artifacts]]
- `CLAUDE_CODE_DISABLE_POWERSHELL_PARSER_OVERLAP=1` stops a slow PowerShell parser before its retry — [[environment-variables]]

## Releases 2.1.326 to 2.1.332

- Skills from MCP servers (beta) show as `server:skill` in the `/` menu, and a `PreSkillShellCommand` hook event can refuse a skill's inline shell commands as it loads — [[skills]], [[hooks]]
- Code Mode works with agent teams, with OpenTelemetry enabled, with telemetry or feature flags off, and in terminal sessions on Bedrock, Google Cloud's Agent Platform, Foundry and Claude Platform on AWS — [[tools-reference]]
- `/tasks` also lists scheduled tasks, `/loop` wakeups, the goal and forks, and recurring tasks and `/loop` run up to 30 days — [[routines-and-scheduling]]
- `ExitWorktree` asks before removing a worktree that may hold unsaved work and refuses while background work may still run in it — [[worktrees-and-background-work]]
- Auto mode covers Opus 4.6 and Sonnet 4.6 on Bedrock, Agent Platform, Foundry and the Claude apps gateway, and `sonnet` means Sonnet 5.5 on Agent Platform and Foundry (Foundry's default model; `opus` is Opus 5.5 there) — [[permissions-and-modes]], [[cloud-providers]]
- The sandbox, permission checks and path checks are stricter in many cases, and sandboxed commands no longer write to some sensitive home folders by default (`sandbox.filesystem.allowWrite` can allow some) — [[sandboxing-and-security]]
- `/code-review` reports only bugs and CLAUDE.md violations on most models, marking findings Important, Pre-existing or Nit; `/simplify` covers cleanups — [[ci-cd-and-code-review]]
- `claude mcp add-json <name> -` reads the server JSON from stdin, and `"onFailure": "block"` works for `mcp_tool` hooks — [[mcp]], [[hooks]]
- `/tui classic` names the non-fullscreen renderer, `/help <command>` shows a command's usage, and `/status` lists broken config files and why features are off — [[slash-commands]]
- `/schedule`, permission prompts and `/loop` say "cloud scheduled task" instead of "routine"; `/routines` still works — [[routines-and-scheduling]]
- `CLAUDE_CODE_DISABLE_SHELL_HEAD_START=1`, `CLAUDE_CODE_DISABLE_RESPONSE_COMPRESSION`, `CLAUDE_CODE_FULL_SIGN_IN_LINK=1`, `CLAUDE_CODE_DISABLE_DEFERRED_TOOL_RESUME` and `OTEL_RESOURCE_INCLUDE_HOST` are new — [[environment-variables]]
- `claude auth login` applies the settings of organizations managed in Anthropic's Enterprise Admin Console; the built-in easel mod draws charts — [[enterprise-admin]], [[plugins]]
- Plugin manifests take `optionalDependencies`; the Claude apps gateway takes `oidc.groups_jsonpath` — [[plugins]], [[llm-gateways]]
- VS Code adds `/fork`, `/workflows`, `claudeCode.promptSuggestions`, `claudeCode.escapeStopsClaude`, `claudeCode.pinPrompt` and `claudeCode.contextUsageThreshold` — [[ide-integrations]]

## Releases 2.1.299 to 2.1.325

- Claude Fable 5.2 (`claude-fable-5-2`) is the default Fable model: 1M context, $8/$40 per MTok; saved Fable 5.1 picks move to `fable`, and fast mode works on Vertex in the global, us and eu regions — [[claude-models]]
- Code Mode is an experimental opt-in in which Claude writes JavaScript to call its tools — [[tools-reference]]
- Sandboxed Bash commands follow the normal permission flow unless `sandbox.autoAllowBashIfSandboxed: true`; `permissions.denyInsteadOfPrompting` denies a call that would wait on a prompt, and `permissions.blockWritesOutsideWorkingDirectories` makes Write, Edit and NotebookEdit refuse outside paths in every mode — [[permissions-and-modes]]
- Sandbox: `sandbox.allowNestedUserNamespaces` lets Linux commands create user namespaces, and `git worktree add`, `move` and `remove` fail read-only inside it — [[sandboxing-and-security]]
- Idle compaction summarizes a 200K+ token conversation left idle (about 54 minutes in the terminal), with `"idleCompaction": false` and `CLAUDE_CODE_IDLE_COMPACT_MIN_TOKENS` to tune it, and an `Idle compaction` row in `/config` — [[context-window]]
- A model ID Claude Code doesn't recognize assumes a 1M window; `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` keeps 200K, and `CLAUDE_CODE_MAX_CONTEXT_TOKENS` also sets the window of unrecognized `claude-` IDs — [[models-and-effort]]
- `CLAUDE_CODE_AUTO_MODE_MODEL` picks the client-side auto mode classifier's model, and `/auto-mode-setup` teaches auto mode about your environment, including on cloud providers and gateways — [[permissions-and-modes]]
- `CLAUDE_CODE_SUBAGENT_EFFORT` sets subagent effort, `CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES=1` turns off progress summaries, and `/tasks` lists finished subagents under "Earlier in this session" — [[subagents]]
- MCP tasks move to the background right away (`CLAUDE_CODE_DISABLE_MCP_TASK_BACKGROUND` waits instead), and `MCP_SDK_GENERATION=v1` runs the v2 client in a compatibility mode — [[mcp]]
- Plugins: `engines["claude-code"]` in `plugin.json` gates by Claude Code version, `claude plugin validate` type-checks TypeScript hooks modules, and `prependPlugins` and `appendPlugins` mark a remote marketplace's plugins as the organization's — [[plugins]]
- Mods gain `$.model.fork` `effort`, `decider: "person"` on `tool.check`, `virtualText`, `rows` inputs and `$.ui.view({ agentId })` — [[plugins]]
- Claude apps gateway: pooled group budgets, `managed.policy_mode: layered`, `oidc.user_id_claim`, upstream `groups`, a cost report at `GET /v1/organizations/analytics/cost`, `login_notice` and `CLAUDE_GATEWAY_LOG_FORMAT=json`; Bedrock upstreams add `guardrail_trace` and `guardrail.input_tagging` — [[llm-gateways]]
- `claude remote-control --settings <file>` applies settings to every session it starts and exits with status 4 or 69 so a service manager can restart it — [[claude-code-on-the-web]]
- OpenTelemetry adds the `claude_code.safety_event` event, `classifier_verdict` and `permission_mode` on `tool_decision`, GenAI span attributes and `anthropic.plan` attributes — [[enterprise-admin]]
- `CLAUDE_CODE_DISABLE_FILE_MENTIONS`, `CLAUDE_CODE_DISABLE_ULTRATHINK` and `CLAUDE_CODE_DISABLE_FEATURE_FLAGS` switch off file-content mentions, the `ultrathink` keyword and feature-flag fetching — [[environment-variables]]
- `/claude-api` takes `latency-optimize`, `api-version` and `managed-agents-secure`; `/usage` shows spend for gateway developers with no limit — [[slash-commands]]
- Vim mode gains the `%` bracket motion, and click-to-send works on a queued message in fullscreen — [[interface]]
- Code Review gets Quick, Standard and Deep levels, a Download CSV cost export and `@claude review stop` — [[ci-cd-and-code-review]]
- VS Code adds prompt suggestions (`promptSuggestionEnabled`), LaTeX rendering, live command output and a trust prompt for untrusted folders — [[ide-integrations]]
- Claude Tag supports Slack Connect channels and voice clips, a Skills analytics view, and Compliance API access to sessions on Enterprise — [[slack-and-claude-tag]]
- Cloud sessions can start with No repository and show MCP link and form cards — [[claude-code-on-the-web]]

## October 2026

- Claude Sonnet 5.5 (`claude-sonnet-5-5`) and Claude Haiku 5.5 (`claude-haiku-5-5`) are the default Sonnet and Haiku models on the Anthropic API, each with a 1M window — [[claude-models]]
- Terminal and VS Code sessions start in auto mode on every plan and provider when no mode is configured — [[permissions-and-modes]]
- Ultracode is its own toggle in `/effort` and stays on at any effort level — [[models-and-effort]]
- Opus 4.7 and later and Fable default to a 1M window on Bedrock, Vertex, Foundry and the Claude apps gateway — [[models-and-effort]]
- Claude Mods let plugins change deeper behavior, and the built-in `You should know` mod flags what you might miss — [[plugins]]
- `allowedProviders`, `availableModelsMatch` and `deniedModels` managed settings limit providers and models — [[enterprise-admin]]
- `onFailure: "block"` makes a command or HTTP hook that fails block the action — [[hooks]]
- Subagents take `autoCompactWindow`, the Agent tool takes `effort`, and `CLAUDE_CODE_WORKFLOW_SUBAGENT_MODEL` pins workflow agents — [[subagents]]
- `claude purge` replaces `claude project purge`, and `claude --desktop` opens the desktop app on a directory — [[cli-reference]]
- `/doctor prompt-audit`, `/mcp reconnect all` and `/code-review --max-findings` — [[slash-commands]]
- Claude apps gateway upstreams take a `models:` list and `timeouts.upstream_ttfb_ms`, a `mantle` provider is added, and PostgreSQL 11 is the minimum — [[llm-gateways]]
- An interactive session's WebSearch budget refills at 100 calls an hour; WebFetch takes `offset` and Read takes `allow_large` — [[tools-reference]]
- MCP tool descriptions and server instructions are capped at 4,096 characters up front — [[mcp]]
- Background Bash and PowerShell commands stop at their timeout only in unattended sessions — [[worktrees-and-background-work]]
- Claude in Chrome can't be turned on from a project's settings files — [[chrome-and-computer-use]]
- `!fast` switches a Claude Tag thread to fast mode — [[slack-and-claude-tag]]

## September 2026

- Claude Opus 5.5 (`claude-opus-5-5`) is the default model on every plan: 1M context, $4/$20 per MTok, `medium` default effort — [[claude-models]]
- The auto mode classifier runs server-side by default on the Claude API, Enterprise, cloud providers and gateways, with no charge for its overhead; `CLAUDE_CODE_AUTO_MODE_SERVER=0` opts out — [[permissions-and-modes]]
- Claude Code reads `AGENTS.md` in a project with no CLAUDE.md — [[claude-md-and-memory]]
- Terminal sessions sync the skills and plugins enabled on your claude.ai account — [[skills]]
- Send now (`Ctrl+Enter`) sends queued messages at once and moves running tools to the background — [[interface]]
- `maxProseWidth` caps prose width, and `"attribution": false` hides all commit and PR attribution — [[settings]]
- MCP servers open browser flows through URL-mode elicitation; `CLAUDE_CODE_MAX_MCP_DESCRIPTION_LENGTH` sets the description cap — [[mcp]]
- The TaskOutput tool is removed; Claude reads background output files with `Read` — [[tools-reference]]
- Claude apps gateway Bedrock upstreams take `assume_role` and a Bedrock `guardrail` — [[llm-gateways]]
- VS Code opens typed `/status`, `/sandbox`, `/chrome`, `/export`, `/skills` and `/plan` as dialogs — [[ide-integrations]]
- `CLAUDE_CODE_MCP_STARTUP_WAIT_MS` bounds a non-interactive first turn's wait for connecting MCP servers — [[mcp]]
- Every install uses the v2 MCP client with 2026-07-28 protocol negotiation — [[mcp]]
- `CLAUDE_CODE_GATEWAY_HINT_HEADERS=1` sends routing-hint headers to an LLM gateway — [[llm-gateways]]
- The `claude_code.managed_settings_resolved` OTel event reports managed-settings sources, and spans carry `effort` — [[enterprise-admin]]
- A Remote Control session forks from the Claude app into a background session on your own computer — [[claude-code-on-the-web]]
- A cloud session's diff view compares its changes against any branch with **Compare against** — [[claude-code-on-the-web]]
- VS Code carries on the step a window reload interrupted — [[ide-integrations]]
- A **Guests** setting in Claude Tag's Add channel and Add workspace forms sets guest access up front — [[slack-and-claude-tag]]
- `claude plugin eval` scores a plugin against test cases, with and without it — [[plugins]]
- `--json` on `claude plugin install`, `uninstall`, `update`, `enable` and `disable` prints one JSON result — [[plugins]]
- `--plugin-dir` pointed at a folder loads every immediate subfolder that has a manifest — [[plugins]]
- `maxEffortLevel`, at the top level or per model under `modelSettings`, caps the effort level on every provider — [[models-and-effort]]
- Fast mode works in cloud sessions, including self-hosted runners, with `/fast on` — [[models-and-effort]]
- WebFetch has a five-minute download deadline (`CLAUDE_CODE_WEBFETCH_DEADLINE_MS`) — [[tools-reference]]
- Monitor watches always carry a deadline (30 minutes, 10 in `-p` runs) and notify Claude to re-arm — [[tools-reference]]
- Desktop panes pop out into their own windows and dock back later — [[desktop-app]]
- Typing `/` mid-prompt opens a list of matching commands; a plugin skill matches without its prefix — [[interface]]
- The `/config` panel takes mouse input in fullscreen rendering — [[interface]]
- In VS Code, the agent count opens an agent map, and the command menu's Customize section edits hooks and permission rules — [[ide-integrations]]
- Claude picks a browser-tab icon for each artifact it publishes — [[artifacts]]
- Per-command `allowed_domains` in auto mode with sandboxing opens only the hosts a command needs, for that command alone — [[sandboxing-and-security]]
- `omitClaudeMd` in agent frontmatter and `--agents` JSON runs a subagent without user, project and local CLAUDE.md, and a subagent's result arrives indented under a subagent-output header, so its text can't pass as session instructions — [[subagents]]

## August 2026

- Claude Fable 5.1 in Claude Code with a 1M-token context window — [[claude-models]]
- Auto mode is the default permission mode on Pro, Max and Team plans, and `--restricted` starts a session without the command-running tools or your user and project settings — [[permissions-and-modes]]
- Cross-session messaging passes findings between your sessions on macOS and Linux; `@` in the prompt mentions another session by name — [[worktrees-and-background-work]]
- Self-hosted environments run cloud sessions on your own infrastructure, in public beta on Team and Enterprise; a machine running `claude remote-control` appears as a device card in the phone app's Code tab — [[claude-code-on-the-web]]
- Fork mode is on in interactive sessions: Claude can hand a side task to a subagent that inherits the conversation — [[subagents]]
- `/design` drafts editable artboards in the CLI and Desktop and implements the one you pick, a research preview — [[artifacts]]
- The built-in Concise output style leads with the result and skips preamble; `/diff` opens a live panel beside the conversation in fullscreen rendering — [[interface]]
- `/skill-doctor` shows what each skill costs in context and how often it is used — [[skills]]
- `/resume` in the Desktop prompt box picks up a session you started in the CLI — [[desktop-app]]
- Claude drafts a feedback report you review and send from `/feedback` — [[slash-commands]]
- The `modelPicker` setting controls which models `/model` lists; `ANTHROPIC_DEFAULT_MODEL` sets the model new sessions start on — [[models-and-effort]]
- Computer use in the Desktop app runs in the background on macOS on Pro and Max — [[chrome-and-computer-use]]
- The Desktop session-limit card offers Auto-continue when limits reset — [[costs-and-usage]]
- GitLab merge request URLs work with `--worktree` and agent view; marketplaces clone bare `gitlab.com` URLs — [[ci-cd-and-code-review]]
- VS Code gets Focus view — [[ide-integrations]]

## July 2026

- Claude Opus 5 arrives with a 1M-token context window and fast mode at $10/$50 per MTok — [[claude-models]]
- Claude Sonnet 5 arrives with a native 1M-token context window and adaptive thinking on by default — [[claude-models]]
- Auto mode runs on Amazon Bedrock, Google Cloud's Agent Platform and Microsoft Foundry with no opt-in variable — [[cloud-providers]]
- Auto mode blocks transcript tampering and asks before `rm -rf` on unresolved variables — [[permissions-and-modes]]
- Subagents run in the background by default, and agent view rows show a state word with a classifier-written headline — [[subagents]]
- `/fork` copies the conversation into a new background session while you keep working — [[worktrees-and-background-work]]
- Artifacts reach live data through each viewer's own MCP connectors, with public sharing links and editor roles on Team and Enterprise — [[artifacts]]
- `/doctor` is a full setup checkup that proposes fixes; `/checkup` is its alias — [[troubleshooting]]
- Screen reader mode replaces the visual terminal interface with linear text — [[interface]]
- Claude in Chrome is generally available on all direct Anthropic plans — [[chrome-and-computer-use]]
- The Desktop app gets an in-app browser, an iOS Simulator pane in public beta, and a Linux beta on Ubuntu and Debian — [[desktop-app]]
- The Claude Security plugin runs a multi-agent vulnerability scan and turns findings you pick into patches — [[plugins]]
- `/code-review` runs as a background subagent — [[ci-cd-and-code-review]]
- `/radio` opens Claude FM lo-fi radio — [[slash-commands]]

## June 2026

- Artifacts turn a session's output into a live shareable page on claude.ai — [[artifacts]]
- Deny and ask rules match tool parameters with `Tool(param:value)`, for example `Agent(model:opus)`; auto mode blocks destructive git commands when you didn't ask to discard local work, and prompts before writing files that can run code in `acceptEdits` — [[permissions-and-modes]]
- `/config key=value` sets any setting from the prompt, in `-p` and from Remote Control — [[settings]]
- `claude mcp login` authenticates a configured MCP server from your shell; `claude mcp logout` clears its credentials — [[mcp]]
- Subagents can spawn their own subagents, with background chains capped at five levels; background subagents surface permission prompts in the main session — [[subagents]]
- `fallbackModel` configures up to three fallback models tried in order — [[models-and-effort]]
- `/cd` moves a session to a new working directory without rebuilding the prompt cache — [[slash-commands]]
- `claude --safe-mode` starts with all customizations disabled for troubleshooting — [[troubleshooting]]
- `/plugin list` prints your installed plugins inline — [[plugins]]
- Managed deployments can require an approved Claude Code version range — [[enterprise-admin]]
- Shell mode explains command output without a second prompt (`! npm test`) — [[interface]]
- `/rewind` can resume a conversation from before `/clear` — [[sessions-and-checkpoints]]

## May 2026

- Agent view: `claude agents` opens one screen for every session, showing what is running, blocked or done; background sessions appear in `/resume` and stay alive when pinned, and `worktree.baseRef` branches new worktrees from the remote default or local `HEAD` — [[worktrees-and-background-work]]
- Dynamic workflows orchestrate dozens to hundreds of subagents from a script Claude writes — [[workflows]]
- `/goal` keeps Claude working across turns until a completion condition holds — [[prompting-and-workflows]]
- `/effort xhigh` for the hardest tasks, and fast mode at $10/$50 per MTok — [[models-and-effort]]
- `/usage` breaks plan limits down by skill, subagent, plugin and MCP server — [[costs-and-usage]]
- `/code-review` reports correctness bugs — [[ci-cd-and-code-review]]
- The Rewind menu compresses earlier context with "Summarize up to here" — [[sessions-and-checkpoints]]
- Plugins load from `.zip` archives and URLs: `--plugin-dir` takes archives and `--plugin-url` fetches one for the session; the security-guidance plugin reviews Claude's changes for vulnerabilities as it works — [[plugins]]
- Auto mode hard deny rules block actions regardless of allow exceptions — [[permissions-and-modes]]
- Hooks see the active effort level through `effort.level` and `$CLAUDE_EFFORT` — [[hooks]]
- History search spans all your projects, with `Ctrl+R` and `Ctrl+S` to cycle its scope — [[interface]]

## April 2026

- Routines fire templated cloud agents from a schedule, a GitHub event or an API call; `/loop` self-paces when you omit the interval — [[routines-and-scheduling]]
- The `xhigh` effort level with an interactive `/effort` slider — [[models-and-effort]]
- Computer use comes to the CLI as a research preview, for verification only a GUI can do — [[chrome-and-computer-use]]
- The Monitor tool streams background events into the conversation, so Claude can tail logs live — [[tools-reference]]
- `/ultrareview` runs a fleet of bug-hunting cloud agents and lands findings back in the CLI or Desktop (`claude ultrareview` does it from CI and scripts), and `/autofix-pr` turns on PR auto-fix from your terminal — [[ci-cd-and-code-review]]
- `/team-onboarding` packages your setup into a replayable guide, and `/powerup` teaches features in interactive lessons — [[slash-commands]]
- Mobile push notifications ping your phone when a long task finishes or Claude needs you — [[claude-code-on-the-web]]
- The CLI ships as native binaries; on Windows, Git for Windows is optional because Claude Code uses PowerShell as its shell tool, and sign-in works without a browser callback via `claude auth login` — [[install-and-setup]]
- `claude project purge` cleans up local state for a project — [[cli-reference]]
- Pasting a PR URL into `/resume` finds the session that created it — [[sessions-and-checkpoints]]
- Session recap shows what happened while the terminal was unfocused; custom themes ship from `/theme` or a plugin — [[interface]]
- A per-tool MCP result-size override reaches 500K, and plugin executables land on the Bash tool's `PATH` — [[mcp]]

## March 2026

- Auto mode: a classifier handles permission prompts, running safe actions and blocking risky ones — [[permissions-and-modes]]
- Computer use in the Desktop app — [[chrome-and-computer-use]]
- PR auto-fix on cloud sessions — [[ci-cd-and-code-review]]
- A native PowerShell tool for Windows — [[tools-reference]]
- Conditional `if` hooks — [[hooks]]
