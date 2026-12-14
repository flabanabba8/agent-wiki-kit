---
title: Headless Mode (claude -p)
type: how-to
tldr: "Run Claude Code non-interactively in scripts"
sources:
  - raw/docs/official/headless.md
  - raw/docs/official/cli-reference.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[agent-sdk]]", "[[cli-reference]]", "[[permissions-and-modes]]", "[[ci-cd-and-code-review]]", "[[agent-sdk-control]]", "[[hooks]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [claude-p, print-mode, non-interactive-mode, bare-mode, json-output]
---

# Headless Mode (`claude -p`)

`claude -p` (or `--print`) runs Claude Code without the interactive interface. It uses the same tools, agent loop and context management, and fits scripts, build steps and CI. For typed message objects, callbacks and native structured output in Python or TypeScript, use the [[agent-sdk]]. For GitHub Actions and GitLab pipelines, see [[ci-cd-and-code-review]]. Every flag is listed in [[cli-reference]].

```bash
claude -p "What does the auth module do?"
claude -p "Find and fix the bug in auth.py" --allowedTools "Read,Edit,Bash"
```

## Basics

- **Exit status:** 0 on success and non-zero on failure. Invalid flags go to stderr before the run starts. A failure inside the run, such as missing auth, is printed as the result on stdout.
- **Stdin** is read, so piping works: `cat build-error.txt | claude -p 'concisely explain the root cause of this build error' > output.txt`. Piped input is capped at **10MB**. For larger inputs, write a file and reference it.
- **Incompatible flags:** `--bg` is rejected, and so is `--cloud` with a task description.
- **Skills and custom commands** work: start the prompt with `/skill-name`. Skills from MCP servers aren't supported. Terminal-only built-ins such as `/login` don't. `/model`, `/effort`, `/fast`, `/color` and `/rename` take their value as an argument, `/output-style` switches or lists output styles, `/mcp` prints a server-status summary, and `/config key=value` changes a setting (for example `/config verbose=true`).
- **Session persistence:** add `--no-session-persistence` to keep a run from being saved or resumed.

## Bare mode

`--bare` skips auto-discovery of your hooks, skills, custom commands, subagents, MCP servers, auto memory and CLAUDE.md. It is the recommended mode for scripted and SDK calls that don't need hooks, because the result doesn't depend on what is in a teammate's `~/.claude` or the repository. The docs say it will become the default for `-p` in a future release.

```bash
claude --bare -p "Summarize README.md" --allowedTools "Read"
```

- Bare mode still reads settings files and their permission rules, but a hook in `~/.claude/settings.json` or an MCP server in the project's `.mcp.json` doesn't run.
- Bare mode doesn't use your claude.ai login, your Console login, the system keychain or `CLAUDE_CODE_OAUTH_TOKEN`. Set `ANTHROPIC_API_KEY`, or supply `apiKeyHelper` in `--settings`. Bedrock, Google Cloud's Agent Platform and Foundry read their own credentials.
- Claude gets the Bash, file read and file edit tools. Load anything else explicitly:

| To load | Flag |
|---|---|
| System prompt additions | `--append-system-prompt`, `--append-system-prompt-file` |
| Settings | `--settings <file-or-json>` |
| MCP servers | `--mcp-config <file-or-json>` |
| Custom agents | `--agents <file-or-json>` |
| A plugin | `--plugin-dir <path>`, `--plugin-url <url>` |

`--add-dir` directories still load their `.claude/skills/` in bare mode, but not their commands or agents.

Hooks passed with `--settings`, or in the `hooks/hooks.json` or `hooks` manifest key of a plugin loaded with a flag, still don't run in bare mode, and neither do Agent SDK hook callbacks. Bare mode also limits the running session:

- **MCP servers:** only servers supplied on the command line (for example `--mcp-config`) connect. An interactive bare session skips the automatic IDE connection unless you pass `--ide`.
- **System reminders:** Claude gets prompts and tool results without system reminders. It isn't told when a file it edited earlier changes on disk, and it doesn't get the skill list, including skills from an `--add-dir` folder.
- **Background tasks:** background commands and background subagents are unavailable, as with `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS`. A command that hits its timeout stops instead of moving to the background.

> **Security note.** Without `--bare`, a `-p` run in a folder you never trusted still runs the hooks in that project's `.claude/settings.json` and connects the servers in its `.mcp.json`. There is no trust dialog and no per-server approval. Use `--bare` on untrusted checkouts. See [[hooks]] and [[permissions-and-modes]].

## Output formats

| `--output-format` | Output |
|---|---|
| `text` (default) | Plain text |
| `json` | A single object with `result`, `session_id`, usage metadata, `total_cost_usd` and a per-model cost breakdown (client-side estimates; with `--continue`/`--resume` they include earlier runs' spend) |
| `stream-json` | Newline-delimited JSON events. Find each `result` message by `type`: a message such as a task notification can follow a result and start another turn |

```bash
claude -p "Summarize this project" --output-format json | jq -r '.result'
```

### Structured output

Combine `--output-format json` with `--json-schema`. The schema-shaped data is returned in `structured_output`:

```bash
claude -p "Extract the main function names from auth.py" \
  --output-format json \
  --json-schema '{"type":"object","properties":{"functions":{"type":"array","items":{"type":"string"}}},"required":["functions"]}' \
  | jq '.structured_output'
```

If the schema itself is invalid, Claude Code exits with `Error: --json-schema is not a valid JSON Schema`. The `format` keyword is accepted as an annotation but not enforced. If a run ends without valid structured output, such as when Claude declines the request, the response has no `structured_output` field, so check it is present before using it.

### Streaming

```bash
claude -p "Write a poem" --output-format stream-json --verbose --include-partial-messages | \
  jq -rj 'select(.type == "stream_event" and .event.delta.type? == "text_delta") | .event.delta.text'
```

Useful events and fields:
- **`system/init`** comes first, after any `plugin_install` or hook events. It lists the model, tools, `mcp_servers`, `plugins`, and a `capabilities` array for feature detection. **Fail CI on a non-empty `plugin_errors` or `mcp_server_errors`.** An `--mcp-config` entry that fails validation is skipped and the run still exits cleanly. With `-p`, Claude Code waits up to `MCP_TIMEOUT` (30 seconds by default) for pending MCP servers.
- A `plugin_errors` entry for a `--plugin-dir` that fails to load carries the resolved absolute `path` (v2.1.283 or later). With a terminal on stderr, Claude Code also prints a startup warning for skipped MCP config entries; captured stderr gets none, so rely on `mcp_server_errors`.
- **`system/api_retry`** reports `attempt`, `max_retries`, `retry_delay_ms`, `error_status` and an `error` category such as `rate_limit`, `overloaded` or `authentication_failed`.
- **Subagent messages** (including forked skills) carry the ID of the Agent or Skill tool call that started them in `parent_tool_use_id`, which is `null` for the main conversation. A forked skill started by passing `/<skill-name>` as the prompt has no tool call: its `parent_tool_use_id` starts with `forked-command-` and its messages arrive together after it finishes (match on the prefix). By default only their `tool_use`/`tool_result` blocks appear. Add `--forward-subagent-text` or `CLAUDE_CODE_FORWARD_SUBAGENT_TEXT` to include text and thinking at every nesting depth. Minimum versions for complete forwarding: v2.1.86 for a forked skill's `tool_use`/`tool_result` blocks, v2.1.265 for its first `user` message and text, v2.1.275 for nested spawns, v2.1.287 for skills started from the prompt.
- **`system/plugin_install`** events are emitted when `CLAUDE_CODE_SYNC_PLUGIN_INSTALL` is set.
- If stdin is `stream-json`, use `--input-format stream-json`. `--replay-user-messages` echoes user messages back and needs both formats set to `stream-json`.
- On Windows, `-p` warns when stdin is a named pipe that nothing has connected to, and `stream-json` input exits with an error.
- `claude -p` warns when it can't save its transcript.
- On Vertex and Foundry, when a server error cuts off a response, `claude -p` and subagents wait between retries and retry up to the retry limit.

## Budgets and limits

| Flag | Effect |
|---|---|
| `--max-budget-usd 5.00` | Stops once API spend reaches the cap. Subagent spend counts; totals restored by `--continue`/`--resume` don't. At the cap, spawning a subagent fails with `Budget limit reached` and running background subagents are stopped |
| `--max-turns 3` | Limits agentic turns and exits with an error at the limit. There is no limit by default |

Both apply in print mode only. For cost tracking in general, see [[costs-and-usage]].

## Permissions in automation

In `-p`, the starting permission mode is **Manual** on every plan. Nobody is there to answer prompts, so set a baseline:

```bash
claude -p "Run the test suite and fix any failures" --allowedTools "Bash,Read,Edit"
claude -p "Apply the lint fixes" --permission-mode acceptEdits
claude -p "Update the dependency pins and run the tests" --permission-mode auto --permission-prompts none
```

- `--allowedTools` uses permission rule syntax. `Bash(git commit *)` matches `git commit` with or without arguments. The space before `*` matters, because `Bash(git commit*)` would also match `git commit-tree`.
- Listing `Read` and `Edit` skips prompts for file access (except reads from network paths); listing `Bash` does the same for shell commands except in a run that starts in auto mode. In Manual mode, an unlisted call that needs approval is denied unless a `PermissionRequest` hook or `--permission-prompt-tool` approves it.
- `--permission-mode` options:
  - `auto`: a classifier reviews most actions.
  - `dontAsk`: anything that would prompt is denied, while reads, read-only commands and allowed tools still run. Good for locked-down CI, though an installed mod can still approve some calls.
  - `acceptEdits`: file writes and common filesystem commands are auto-approved, except `mv`, which needs an allow rule ([[permissions-and-modes]]).
- `--permission-prompts none` fits runs with no one to answer. It doesn't consult or wait on a permission host (an SDK `canUseTool` callback or `--permission-prompt-tool`), and it denies anything that would prompt unless a `PermissionRequest` hook allows it. It tells Claude not to retry, removes `AskUserQuestion`, and cancels MCP elicitations that no `Elicitation` hook answers. Denials appear as `permission_denied` messages and in the result's `permission_denials`. The flag lasts one run; to deny prompts in later runs too, set `permissions.denyInsteadOfPrompting` to `true` in user or managed settings.

`claude -p` stops before continuing another account's or API key's session; `--allow-account-switch` or `CLAUDE_CODE_DISABLE_ACCOUNT_DIALOG=1` lets it continue.

Details of modes and rule syntax: [[permissions-and-modes]]. For SDK-side callbacks, see [[agent-sdk-control]].

## Multi-step conversations

```bash
claude -p "Review this codebase for performance issues"
claude -p "Now focus on the database queries" --continue

session_id=$(claude -p "Start a review" --output-format json | jq -r '.session_id')
claude -p "Continue that review" --resume "$session_id"
```

`--resume` finds a session ID in any project on the machine, and also accepts the absolute path to a `.jsonl` transcript. With `--continue`, a finished background session can be picked up, but not one that is still running. For more on sessions, see [[sessions-and-checkpoints]].

## System prompt

`--append-system-prompt` adds to the default prompt, and `--system-prompt` replaces it:

```bash
gh pr diff "$1" | claude -p \
  --append-system-prompt "You are a security engineer. Review for vulnerabilities." \
  --output-format json
```

In a `--system-prompt` that contains a `__SYSTEM_PROMPT_DYNAMIC_BOUNDARY__` line, the text above the line gets its own cache breakpoint (Claude Code v2.1.275 or later). Replacing the prompt with `--system-prompt` also drops the git status snapshot. `--system-prompt-file` and `--append-system-prompt-file` read the text from a file instead of the command line.

## Process lifecycle

- **Waiting for background work:** after Claude's final turn and stdin closing, `-p` stays open for background work Claude started. Idle waiting is capped at 10 minutes by default and the partial result is dropped; change the cap with `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS` (`0` means no cap). Background work can stop before it finishes:
  - **Closed stdout:** with `--input-format stream-json`, closing both stdin and stdout can stop background commands and Monitor watches, with `Nothing reads the output any more` on stderr. Keep reading stdout until the run exits.
  - **Budget cap:** if the run reaches `--max-budget-usd`, the remaining background work is stopped instead of waited on.
  - **Background commands** started by the main conversation: wait until exit or their time limit, then Claude takes one more turn with the outcome.
  - **Background subagents and workflows:** wait until each finishes or the cap ends the wait.
  - **Monitor watches:** wait until the watch times out (5 minutes by default) or the cap hits.
  - **Pending `/loop` wakeups:** waited on in text-prompt runs (not `--input-format stream-json`).
  - After 5 seconds with stderr on a terminal, a `Waiting for background work to finish` line prints (with json or stream-json output, only when stdout isn't a terminal). When background work starts further turns, text output prints each turn's result and json output the last.
- **Slow stream readers:** with `stream-json`, Claude Code waits up to 30 seconds for queued output to drain before exiting.
- **Sandboxed commands:** with the Bash sandbox on, commands such as `aws` or an SSH-signed `git commit` can fail, because from v2.1.341 the sandbox hides common credential locations by default. If retrying outside the sandbox needs approval and nobody is there, the retry is denied. Give the command access to its credentials on the machine that runs the script ([[sandboxing-and-security]]).
- **Subagent commands that background at timeout** can let `-p` exit 0 before they finish. Raise `BASH_DEFAULT_TIMEOUT_MS` above the command's run time, for example `BASH_DEFAULT_TIMEOUT_MS=300000`.
- **MCP work** isn't waited on: MCP tasks on a remote server keep going (resume the session to follow them), and results of auto-backgrounded MCP calls are lost.
- **Deleted working directory:** the session keeps running, `stream-json` carries a warning when a turn starts without it, and shell commands fail until it exists again.
- **Failures exit non-zero:** a startup failure, an auto-mode run whose actions were refused for lack of a safety check, and (in text and json output) lost transcript or `~/.claude.json` writes from a full disk or quota all exit 1 with an error.
- **Heartbeat:** while hooks run long, `-p` and SDK sessions emit a progress heartbeat every 30 seconds so a host doesn't treat the turn as hung.
- **Nested sessions:** a `claude -p` run inside a cloud or self-hosted runner session gets its own session ID. Set `CLAUDE_CODE_DISABLE_NESTED_SESSION_ID=1` on a self-hosted runner to have it use the outer session's ID and transcript.
- **Sign-in expiry:** json results carry `credential_expires_at` for a stored claude.ai sign-in, and text output warns on stderr starting 10 days before it ends.
- **Fork subagents** (`subagent_type: "fork"`) are on by default in `-p`; `CLAUDE_CODE_FORK_SUBAGENT=0` turns them off.
- **Mods** in `.claude/skills` reload when files change in headless sessions; `CLAUDE_CODE_PLUGIN_DIR_WATCH=0` turns that off.
- **Internal errors** make `-p` and SDK sessions report the error and exit with code 1.
- **SIGTERM** exits with code 143 and leaves the current turn unfinished. Claude Code kills running Bash process trees, runs `SessionEnd` hooks and exits. On resume the interrupted turn is left as is and your next prompt drives the conversation; set `CLAUDE_CODE_RESUME_INTERRUPTED_TURN=1` to continue it instead. To end a turn cleanly, send SIGINT (or call the SDK's `interrupt()`) first.
- `claude -p --worktree` skips the workspace trust check and never cleans up its worktree (see [[worktrees-and-background-work]]).

## Compaction

With no auto-compact window set, `claude -p` and Agent SDK sessions use `auto`, a size Anthropic tunes per model. Set the auto-compact window in settings to opt out ([[context-window]]).

## Recipes

Typo linter in `package.json`:

```json
{ "scripts": { "lint:claude": "git diff main | claude -p \"you are a typo linter. for each typo in this diff, report filename:line on one line and the issue on the next. return nothing else.\"" } }
```

Commit staged changes with one narrowly scoped rule (Claude can run the read-only `git diff --staged` without one):

```bash
claude -p "Look at my staged changes and create an appropriate commit" \
  --allowedTools "Bash(git commit *)"
```
