---
title: Hooks
type: reference
tldr: "Hook events, exit codes, blocking a command"
sources:
  - raw/docs/official/hooks.md
  - raw/docs/official/hooks-guide.md
  - raw/docs/official/features-overview.md
  - raw/docs/official/sub-agents.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[settings]]", "[[permissions-and-modes]]", "[[subagents]]", "[[skills]]", "[[plugins]]", "[[mcp]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [claude-code-hooks, pretooluse-hook, hook-events, settings-json-hooks, block-destructive-shell-command, stop-a-command-before-it-runs]
---

# Hooks

A hook is a handler (shell command, HTTP endpoint, MCP tool call, LLM prompt or agent) run at a lifecycle event. A blocking `PreToolUse` hook enforces what a CLAUDE.md rule only requests. A plugin can also register hooks as JavaScript functions that run inside Claude Code; those are mods ([[plugins]]) and work alongside the hooks on this page.

## Configure

A hook config has three levels: an event, a matcher group, and one or more handlers.

```json
{ "hooks": { "PreToolUse": [ { "matcher": "Bash", "hooks": [
  { "type": "command", "if": "Bash(rm *)", "command": "${CLAUDE_PROJECT_DIR}/.claude/hooks/block-rm.sh", "args": [] }
] } ] } }
```

| Location | Scope |
| :-- | :-- |
| `~/.claude/settings.json` | All your projects |
| `.claude/settings.json` | One project, committable |
| `.claude/settings.local.json` | One project, not committed |
| Managed policy settings | Organization |
| Plugin `hooks/hooks.json` | While the plugin is enabled |
| Skill frontmatter | From invocation until you exit or run `/clear` or `/resume` (`once` removes one sooner) |
| Subagent frontmatter | While that subagent runs |

- Hooks merge across sources and matching handlers run in parallel.
- Tool-event hooks from settings, managed policy and plugins also fire inside subagents (input carries `agent_id`, `agent_type`).
- `/hooks` in a terminal session lists configured hooks read-only and says where each is defined.
- `"disableAllHooks": true` turns hooks off, but only managed settings can disable managed hooks; managed `allowManagedHooksOnly` blocks user, project, local and plugin hooks. Precedence: [[settings]].

## Hook events

"Blocks" is what exit code 2 does.

| Event | Fires | Matcher filters | Blocks |
| :-- | :-- | :-- | :-- |
| `SessionStart` | Session begins or resumes | `startup`, `resume`, `clear`, `compact`, `fork` | No |
| `Setup` | `--init-only`, or `-p` with `--init` or `--maintenance` | `init`, `maintenance` | No |
| `UserPromptSubmit` | Prompt submitted, before Claude sees it | none | Yes, erases the prompt |
| `UserPromptExpansion` | A typed command expands into a prompt | command name | Yes |
| `PreSkillShellCommand` | Before a skill's injected shell command runs (v2.1.332+) | `Bash`, `PowerShell` | Yes, the skill loads without that output |
| `PreToolUse` | Before a tool call runs | tool name | Yes |
| `PermissionRequest` | Tool call needs a permission decision | tool name | No; use `decision` |
| `PermissionDenied` | Auto mode denies a tool call | tool name | No; JSON `retry` |
| `PostToolUse`, `PostToolUseFailure` | Tool call succeeded, or failed | tool name | No; stderr to Claude |
| `PostToolBatch` | Parallel batch resolved, before next model call | none | Yes, stops the loop |
| `Notification` | Claude Code sends a notification | notification type | No |
| `MessageDisplay` | Assistant text streams to screen | none | No |
| `SubagentStart` | Subagent spawned or resumed | agent type | No |
| `SubagentStop` | Subagent finishes | agent type | Yes |
| `TaskCreated`, `TaskCompleted` | `TaskCreate` ran, or a task is marked done | none | Yes; TaskCreated rolls back |
| `Stop` | Claude finishes responding | none | Yes, continues |
| `StopFailure` | Turn ends on an API error | error type | No; output ignored |
| `Interrupt` | An interrupt ends the main conversation's turn (v2.1.335+) | source: `user`, `session`, `system` | No; output ignored |
| `TeammateIdle` | Agent team teammate about to go idle | none | Yes |
| `InstructionsLoaded` | CLAUDE.md or `.claude/rules/*.md` loaded | load reason | No |
| `ConfigChange` | Settings, managed policy or skill file changes | config source | Yes, blocks the reload that follows, except `policy_settings` |
| `CwdChanged` | Working directory changes | none | No |
| `DirectoryAdded` | `/add-dir` or SDK `register_repo_root` | `slash_command`, `register_repo_root` | No |
| `FileChanged` | Watched file changes on disk | literal filenames | No |
| `WorktreeCreate`, `WorktreeRemove` | Worktree created, replacing git, or removed | none | Non-zero exit fails |
| `PreCompact`, `PostCompact` | Before, after compaction | `manual`, `auto` | Only `PreCompact` |
| `PreModelSwitch`, `PostModelSwitch` | Before a requested switch, after the model changes | canonical model name | Only `PreModelSwitch` |
| `Elicitation`, `ElicitationResult` | MCP server requests input, user answered | MCP server name | Yes, denies or declines |
| `SessionEnd` | Session ends | `clear`, `resume`, `logout`, `prompt_input_exit`, `other` | No |

`Notification` types include `permission_prompt` (~6s), `idle_prompt` (~60s after Claude finishes), `auth_success`, `auth_storage_failure` (v2.1.288+, in place of `auth_success` when credentials can't be saved), four `elicitation_*` types, `agent_needs_input`, `agent_completed`, three `quota_auto_resume_*` types and `plugin_notification` (a mod's `$.ui.notify`). Use `PermissionRequest` for an immediate signal. `PreToolUse` doesn't fire for `@`-attached files (use a `Read` deny rule), and `FileChanged` catches writes from any process.

After a terminal session starts or `/clear` runs, Claude Code sends your prompt once the synchronous `SessionStart` hooks finish, so Claude has their context; `Esc` takes the prompt back into the input while it waits. A plugin that finishes loading after the session starts can miss that context. From v2.1.346, `InstructionsLoaded` also fires when `AGENTS.md` is read directly. `Stop` doesn't fire on user interrupts; use `Interrupt`, whose input carries `source`, `reason` (`stop`, `permission_denied`, `rewind`, `other`) and optional `via` (`terminal`, `client`). It doesn't run while Claude Code exits or on a `Ctrl+Enter` send, and `async` and `asyncRewake` are ignored on it.

## Matchers and `if`

- `"*"`, `""` or no matcher matches everything; events marked "none" ignore matchers.
- Letters, digits, `_`, `-`, spaces, `,` and `|` only: an exact name or list (`Edit|Write`). Anything else is an unanchored JavaScript regex (write `^Edit$`).
- MCP tools are `mcp__<server>__<tool>`. Match a whole server with `mcp__memory__.*`; the bare `mcp__memory` matches nothing. Plugin servers use `mcp__plugin_<plugin-name>_<server-name>__<tool>`.
- A `Bash` matcher (including `Bash|PowerShell`, `^Bash$`, `Bash.*`) also runs `PreToolUse` and `PermissionRequest` hooks on shell commands from the Monitor tool (v2.1.314+), but their `allow` and `updatedInput` have no effect there; they can deny or ask. To allow or rewrite, use a matcher that includes Monitor (`Bash|Monitor`, `.*` or none). A `Bash` matcher doesn't run for a WebSocket watch, and `PostToolUse` with one doesn't run for Monitor. `if` rules name `Monitor(tail *)` and match like `Bash(tail *)`.
- `if` holds one permission rule, such as `"Bash(git *)"`, and skips the handler otherwise. A pattern in parentheses works on `Bash`, `PowerShell` and `Monitor` (the command), `Read`, `Edit`, `Write` and `NotebookEdit` (the file path; cover Edit and Write with two handlers) and `Grep` and `Glob` (the `pattern` argument); for other tools use the bare tool name and check the input in the script. It works only on `PreToolUse`, `PostToolUse`, `PostToolUseFailure`, `PermissionRequest`, `PermissionDenied` and `PreSkillShellCommand`; elsewhere the hook never runs. Matching is best-effort, so enforce hard rules with permissions ([[permissions-and-modes]]).

## Handler types

Common fields: `type`, `if`, `timeout` (seconds), `statusMessage`, and `once` (skill frontmatter only). On `command`, `http` and `mcp_tool` hooks (`mcp_tool` needs v2.1.328+), `onFailure: "block"` blocks the action when the hook can't start, times out, errors or exits with an unexpected code, instead of letting it through.

- **`command`**: `command`, optional `args`, `async`, `asyncRewake`, `shell` (`bash` or `powershell`). With `args` it runs exec-form — no shell, each element verbatim — so prefer it for path placeholders; without `args` it runs through `sh -c`.
- **`http`**: `url`, `headers`, `allowedEnvVars`. The input is POSTed as JSON and a 2xx JSON body is read like stdout; status codes alone can't block. Behind a company proxy with the Bash sandbox on, list each hook's host in `sandbox.network.allowedDomains`. `allowedHttpHookUrls` and `httpHookAllowedEnvVars` restrict URLs and header variables.
- **`mcp_tool`**: `server` (for plugin servers `plugin:<plugin-name>:<server-name>`), `tool`, `input` with `${tool_input.file_path}` substitution. To block or add context, the tool must return a single text content item holding only a JSON output object; `isError: true` is a non-blocking error. Skipped on `Setup` and launch-time `SessionStart`; on blocking events such as `PreToolUse` it waits for a still-connecting server, up to the MCP connect timeout.
- **`prompt`**: `prompt` (with `$ARGUMENTS` for the input JSON), `model` (a fast model by default), `continueOnBlock`. The model returns `{"ok": true}` (the action is handled as without the hook, so permission prompts still apply) or `{"ok": false, "reason": "..."}`; on `Stop` it may add `"impossible": true` to end the turn.
- **`agent`** (experimental): like `prompt`, but a subagent with Read, Grep and Glob gets up to 50 turns. It runs in `dontAsk` mode, so add an allow rule such as `Bash(npm test *)` for commands it must run.

All five types run on `PermissionDenied`, `PostToolBatch`, `PostToolUse`, `PostToolUseFailure`, `PreToolUse`, `Stop`, `SubagentStop`, `TaskCompleted`, `TaskCreated`, `TeammateIdle`, `UserPromptExpansion` and `UserPromptSubmit`. `PermissionRequest` takes every type but `agent`, which is skipped there. `Setup` takes `command` only and `SessionStart` takes `command` and `mcp_tool`; every other event, `PreSkillShellCommand` included, takes `command`, `http` and `mcp_tool`. On `PreSkillShellCommand` a `prompt` or `agent` hook can't run and blocks each matching command.

Default timeouts: 600 s for `command`, `http`, `mcp_tool`; 30 for `prompt`; 60 for `agent` (30 on `UserPromptSubmit`); 30 on `UserPromptSubmit`, `Interrupt` and the model-switch events; 10 on `MessageDisplay`. `SessionEnd` hooks share a 1.5-second budget (up to 60 via per-hook timeouts, or `CLAUDE_CODE_SESSIONEND_HOOKS_TIMEOUT_MS`, which also sets each untimed hook's timeout). A timed-out `PreToolUse` hook doesn't block; a timed-out `PreModelSwitch` hook does. A `timeout` under 1 second counts as 1. Prompt and agent hooks run at most 24 at a time per session (subagents included), plus 12 that have waited longer than their event's timeout. Agent hooks resolve a `model` alias such as `haiku`; an unavailable model falls back to the caller's. In `claude -p` and SDK sessions a progress heartbeat goes out every 30 seconds while hooks run long.

`"async": true` runs a command hook in the background: it can't block, its context reaches Claude next turn, and `-p` teardown cancels it. `asyncRewake` also wakes Claude when the hook exits 2.

## Input

Every event sends JSON (stdin for commands, POST body for HTTP) with `session_id`, `prompt_id`, `transcript_path`, `cwd`, `scratchpad_dir`, `permission_mode`, `effort` and `hook_event_name`, plus event fields. Tool events add `tool_name`, `tool_input` and `tool_use_id`; `PostToolUse` adds `tool_response`. `Stop` and `SubagentStop` carry `stop_hook_active` and `last_assistant_message`. File paths are absolute, with backslashes on Windows. On Windows, remove any `PreToolUse` hook that doubles backslashes: Bash refuses most such commands, and the hook can make `rm` delete the wrong files ([[tools-reference]]). Where `%TEMP%` has a short (8.3) name, temp paths use the long name, so hooks and permission rules should name the long path.

- MCP tool events add `mcp_server` (`name`, `source`); base trust on `source`, not the name.
- A Bash `PostToolUse` can carry `tool_response.bashEditDiff` (`changedFiles`, `createdFiles` and `deletedFiles` (v2.1.335+), and diffs; see `bashEditDiffEnabled` on [[settings]]), a best-effort beta unfit for policy.
- A subagent using `SubagentHandback` (auto mode) delivers its report as that tool's `tool_input.message`, not in `last_assistant_message` or the Agent result's `content`.
- For the built-in `web-fetch` subagent, `SubagentStart` and `SubagentStop` run from managed settings only; elsewhere match `WebFetch` in `PreToolUse` or `PostToolUse`.
- `SubagentStop` also fires for internal agents such as `/btw`, often with an empty `agent_type` that only catch-all matchers match.

## Exit codes

- **0**: success. Stdout that starts with `{` and ends with `}` is parsed as JSON. Plain stdout becomes context only on `UserPromptSubmit`, `UserPromptExpansion`, `SessionStart` and `PostModelSwitch`; elsewhere it goes to the debug log.
- **2**: blocking error on events that can block. The message is the JSON reason if given, else stderr. JSON `"allow"` can't override it, but `continue: false` on `Stop` and `SubagentStop` takes precedence and ends the turn. On `Stop`, `SubagentStop`, `TaskCompleted`, `TeammateIdle` and a plugin's `UserPromptSubmit`, exit 2 with blank stdout and stderr containing `No such file` or `can't open` counts as a missing script and doesn't block.
- **Anything else**: non-blocking. The action proceeds, and a failed `PreToolUse` hook shows a `hook failed` notice with its stderr, unless valid JSON on stdout decides the outcome. **Exit 1 does not block**, so policy hooks must exit 2.

A mistyped script path fails non-blocking, silently disabling the gate.

## JSON output

Exit 0 and print one JSON object. Universal fields: `continue` (`false` ends Claude's turn; inside a subagent, only that subagent stops), `stopReason`, `systemMessage` (a user-visible warning), and `terminalSequence` (allowlisted OSC notifications or BEL, since hooks can't write to `/dev/tty`). Each output string is capped at 10,000 characters; longer text is saved to a file and Claude gets the path plus a 2,000-character preview.

| Events | Decision fields |
| :-- | :-- |
| `UserPromptSubmit`, `UserPromptExpansion`, `PostToolUse`, `PostToolUseFailure`, `PostToolBatch`, `Stop`, `SubagentStop`, `ConfigChange`, `PreCompact` | Top-level `decision: "block"` and `reason` |
| `PreToolUse` | `hookSpecificOutput.permissionDecision`: `allow`, `deny`, `ask`, `defer`; plus `permissionDecisionReason`, `updatedInput`, `additionalContext` |
| `PreModelSwitch` | `permissionDecision`: `allow`, `deny`, `ask` |
| `PermissionRequest` | `hookSpecificOutput.decision`: `behavior`, `updatedInput`, `updatedPermissions`, `message`, `interrupt` |
| `PermissionDenied` | `hookSpecificOutput.retry: true` |
| `TeammateIdle`, `TaskCompleted`, `TaskCreated` | Exit 2 or `decision: "block"` keeps the teammate working or the task open (TaskCreated cancels the task); `continue: false` on the first two sends the teammate idle |
| `PreSkillShellCommand` | Exit 2, `permissionDecision: "deny"` or `decision: "block"`; it can only block, and `ask`, `defer` or `updatedInput` also block |
| `WorktreeCreate` | Path as the last stdout line, or HTTP `worktreePath` |
| `Elicitation`, `ElicitationResult` | `action` and `content` |
| `MessageDisplay` | `displayContent`, display only |
| `SessionStart`, `SubagentStart`, `PostModelSwitch` | `additionalContext`; SessionStart also `initialUserMessage`, `sessionTitle`, `watchPaths`, `reloadSkills` |

- Nest `permissionDecision` and `additionalContext` inside `hookSpecificOutput` with `hookEventName`; top-level copies are silently ignored.
- For `PreToolUse`, the most restrictive answer wins: `deny` > `defer` > `ask` > `allow`. `allow` never overrides deny or ask rules, while `deny` blocks even in `bypassPermissions` mode. `updatedInput` replaces the whole input. `defer` works only in `-p` runs, pausing with `stop_reason: "tool_deferred"` for the caller to resume.
- `updatedInput` from `PreToolUse` and `PermissionRequest` hooks is validated like Claude's own input: unknown keys are dropped and input the tool rejects denies the call. In auto mode with server-side review, a `PreToolUse` hook that returns `updatedInput` with no `permissionDecision` can get the changed call denied, because the server reviewed the input Claude wrote; in interactive terminal and VS Code sessions on a direct Anthropic API connection the denial includes `a hook changed this call's input after auto mode reviewed it`. Claude can issue the changed call again so the server reviews it; if it repeats the changed input exactly, the hook still runs but any `updatedInput` it returns is dropped. From v2.1.339, sessions that connect to Anthropic directly or through a gateway warn about what will change for hooks that edit tool input after auto mode's built-in safety check ends ([[permissions-and-modes]]). If a permission check errors after a `PreToolUse` `allow`, the call is decided as if no hook answered. `PostToolUse` hooks run (with up to 10 seconds) on tool calls that finish after a new message interrupts the turn. Each `PreCompact` hook's output is cut at 10,000 characters.
- `PostToolUse` can replace what Claude sees with `updatedToolOutput`, but the tool already ran.
- Phrase `additionalContext` as facts, not commands (prompt-injection defenses).

## Environment variables

- `CLAUDE_PROJECT_DIR`: the directory the session started in (the worktree with `--worktree`; it doesn't follow a worktree Claude enters later, so read `cwd`). From v2.1.345, after `/cd`, command hooks defined only in the new directory's settings get that directory.
- `CLAUDE_PLUGIN_ROOT` and `CLAUDE_PLUGIN_DATA`: plugin install and persistent data directories.
- `CLAUDE_ENV_FILE`: `SessionStart`, `Setup`, `CwdChanged` and `FileChanged` hooks append `export` lines for later Bash commands.
- `CLAUDE_PLUGIN_ROOT` and `CLAUDE_PLUGIN_DATA` give a plugin's install and data directories, `CLAUDE_EFFORT` the effort level, `CLAUDE_CODE_REMOTE` `"true"` in cloud sessions, and `CLAUDE_PLUGIN_OPTION_<KEY>` each plugin option.

## Security

Command hooks run with your full user permissions. Interactive sessions wait for workspace trust before running settings-file hooks; `-p` and SDK sessions don't, so in unfamiliar repositories pass `--settings '{"disableAllHooks": true}'` ([[sandboxing-and-security]]).

## Recipes

Format after edits and re-inject context after compaction:

```json
{
  "hooks": {
    "PostToolUse": [ { "matcher": "Edit|Write", "hooks": [ { "type": "command", "command": "jq -r '.tool_input.file_path' | xargs npx prettier --write" } ] } ],
    "SessionStart": [ { "matcher": "compact", "hooks": [ { "type": "command", "command": "echo 'Reminder: use Bun, not npm.'" } ] } ]
  }
}
```

- **direnv:** `direnv export bash > "$CLAUDE_ENV_FILE"` on `SessionStart`/`CwdChanged`.
- **Auto-approve plan exit:** a `PermissionRequest` hook with matcher `ExitPlanMode` printing `{"hookSpecificOutput": {"hookEventName": "PermissionRequest", "decision": {"behavior": "allow"}}}`.

### Stop a destructive shell command before it runs

A `Bash` handler that prints `permissionDecision: "deny"` or exits 2 cancels the command and tells Claude why; narrow it with `"if": "Bash(rm *)"`. On `Edit|Write`, exit 2 when `.tool_input.file_path` contains `.env` to protect files. Hard guarantees need a deny rule ([[permissions-and-modes]]).

## Debug

- Test a script by piping sample JSON into it.
- Start with `claude --debug-file /tmp/claude.log` or run `/debug`; `CLAUDE_CODE_DEBUG_LOG_LEVEL=verbose` adds matcher detail.
- JSON ignored: a shell-profile `echo` prepends text to stdout.
- A `Stop` hook can't keep Claude working once structured output matching the JSON schema ends the turn.
- A `Stop` hook stuck blocking: exit early when `stop_hook_active` is true. Claude Code overrides after 8 consecutive blocks (`CLAUDE_CODE_STOP_HOOK_BLOCK_CAP`).
