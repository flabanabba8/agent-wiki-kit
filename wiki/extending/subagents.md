---
title: Subagents
type: reference
tldr: "Built-in and custom subagents, frontmatter"
sources:
  - raw/docs/official/sub-agents.md
  - raw/docs/official/agents.md
  - raw/docs/official/features-overview.md
  - raw/docs/official/hooks.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.326-to-2.1.332.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[agent-teams]]", "[[skills]]", "[[hooks]]", "[[models-and-effort]]", "[[workflows]]", "[[permissions-and-modes]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [custom-agents, agent-tool, forked-subagent, claude-agents-directory]
---

# Subagents

A subagent is a Claude worker with its own context window, system prompt and tools, and it runs under your permission rules. Claude delegates through the Agent tool, and only the subagent's summary returns to your conversation.

## When to use one

- **Use a subagent** when a side task would flood the conversation with output you won't reference again, to enforce tool restrictions, or for self-contained work.
- **Stay in the main conversation** for iterative back-and-forth, heavily shared context and quick targeted changes.
- **Use a skill** for reusable instructions in the main context ([[skills]]); `/btw` for a quick question about what's in context.
- For many parallel sessions, coordinated teammates or scripted fan-out, see [[worktrees-and-background-work]], [[agent-teams]] and [[workflows]].

## Built-in subagents

| Agent | Model | Tools and purpose |
| :-- | :-- | :-- |
| Explore | Inherits the main model, capped at Opus on the Claude API | Codebase search with Bash and MCP tools; Edit, Write and NotebookEdit are excluded. Claude picks a thoroughness: quick, medium or very thorough |
| Plan | Inherits the main model | Designs implementation plans; Claude can use it during plan mode. Has Bash and MCP tools; Edit, Write and NotebookEdit are excluded |
| general-purpose | Follows the model order below | Every tool available to subagents; exploration plus changes |
| claude | Follows the model order below | Catch-all when no specialist fits; default agent for dispatched background sessions |
| statusline-setup | Sonnet | Runs for `/statusline` |
| claude-code-guide | Haiku | Answers questions about Claude Code |
| web-fetch | Haiku, or the conversation's model when Haiku can't be used | Reads web pages in sessions that use it. Skips CLAUDE.md and isn't started in the background. In such a session the main conversation, forks and teammates have no `WebFetch` of their own (other subagents still do) |

Explore and Plan skip CLAUDE.md files and git status, and can finish without giving Claude an ID to resume them with. A user or project subagent named `Explore` replaces the built-in one; give it `model: haiku` to keep exploration cheap.

To restrict built-ins, add `Agent(Explore)` to `permissions.deny`, deny `Agent` entirely, set `CLAUDE_CODE_DISABLE_EXPLORE_PLAN_AGENTS=1` for Explore and Plan alone, or set `CLAUDE_AGENT_SDK_DISABLE_BUILTIN_AGENTS=1` in non-interactive and SDK runs to remove every built-in type.

## Where definitions live

| Location | Scope | Priority |
| :-- | :-- | :-- |
| `.claude/agents/` in the managed settings directory | Organization | 1 (highest) |
| `claude --agents '<json>'` | Current session | 2 |
| `.claude/agents/` | Current project | 3 |
| `~/.claude/agents/` | All your projects | 4 |
| Plugin `agents/` directory | Where the plugin is enabled | 5 (lowest) |

- Directories are scanned recursively; identity comes only from the `name` field. Across nested project directories, the definition closest to the working directory wins. Keep names unique within one directory: if two files declare the same name, only one loads.
- In a plugin, a subfolder becomes part of the scoped name: `agents/review/security.md` in `my-plugin` is `my-plugin:review:security`.
- Plugin subagents ignore `hooks`, `mcpServers` and `permissionMode`. Copy the file into `.claude/agents/` if you need them.
- Claude Code picks up edits in `~/.claude/agents/` and `.claude/agents/` within seconds. Restart after editing agents in an `--add-dir` directory, or when running with `--disable-slash-commands`.
- To create one, ask Claude to write the file or write it yourself; `/agents` only prints a reminder of these locations.

## File format

```markdown
---
name: code-reviewer
description: Reviews code for quality and best practices. Use after code changes.
tools: Read, Glob, Grep
model: sonnet
---

You are a code reviewer. Analyze the code and give specific, actionable feedback.
```

The body becomes the system prompt. A subagent receives that prompt plus environment details, not the Claude Code system prompt. In non-interactive runs, `--append-subagent-system-prompt` (or `--append-subagent-system-prompt-file`) appends text to every non-fork subagent's prompt.

Claude Code silently skips a file lacking `name` or `description`, whose opening `---` isn't the first line, whose `name` starts with `-` or contains `:`, or whose YAML doesn't parse. `claude plugin validate .claude/agents` finds parse errors before a session.

## Frontmatter reference

Only `name` and `description` are required. Names are camelCase and must match exactly; unknown fields are silently ignored.

| Field | Description |
| :-- | :-- |
| `name` | Unique lowercase-and-hyphen identifier. Hooks receive it as `agent_type`. No `:` |
| `description` | When Claude should delegate. Combined descriptions over 15,000 tokens trigger a startup warning |
| `tools` | Allowlist, comma-separated or YAML list. Inherits every tool available to subagents if omitted |
| `disallowedTools` | Denylist, applied before `tools`. A specifier such as `Bash(git push *)` still removes the whole tool |
| `model` | `sonnet`, `opus`, `haiku`, `fable`, a full model ID, or `inherit` |
| `permissionMode` | `default` (alias `manual`), `acceptEdits`, `auto`, `dontAsk`, `bypassPermissions` or `plan` |
| `maxTurns` | Turn cap; output at the cap is marked partial and the subagent can be resumed |
| `skills` | Skills whose full content is preloaded at startup, at most 32, each once |
| `mcpServers` | Servers added to any the subagent inherits: names of configured servers, or inline definitions scoped to this subagent |
| `hooks` | Hooks active only while this subagent runs; `Stop` becomes `SubagentStop` |
| `memory` | Persistent memory scope: `user`, `project` or `local` |
| `background` | `true` keeps it in the background even when Claude asks for the foreground; custom subagents Claude spawns from the main conversation already start there |
| `omitClaudeMd` | `true` skips user, project and local CLAUDE.md files |
| `effort` | `low`, `medium`, `high`, `xhigh` or `max`; the Agent tool's `effort` parameter sets it per call |
| `autoCompactWindow` | Auto-compact earlier than the main conversation's window: it lowers the window set by `CLAUDE_CODE_AUTO_COMPACT_WINDOW` and never raises it |
| `isolation` | `worktree` runs it in a temporary git worktree branched from your default branch; Claude Code can remove it if the subagent makes no changes |
| `color` | Display color, such as `red` or `cyan` |
| `initialPrompt` | First user turn, auto-submitted when the agent runs as the main session (ignored for plugin agents) |
| `experimental` | Map; `cacheTtl: 5m` or `1h` sets this subagent's prompt cache lifetime |

The `--agents` JSON takes a `prompt` field for the system prompt plus `description`, `tools`, `disallowedTools`, `model`, `permissionMode`, `mcpServers`, `hooks`, `maxTurns`, `skills`, `initialPrompt`, `memory`, `effort`, `background`, `omitClaudeMd` and `isolation` (`color` and `experimental` are ignored). With `-p`, `--agents` also takes the path to a JSON file, and `prompt` may be empty.

## Model selection order

Claude Code picks a subagent's model from the first source that applies:

1. The per-invocation `model` parameter Claude passes to the Agent tool (kept when the subagent is resumed). Claude is less likely to pick a costlier model than the session's without being asked.
2. The definition's `model` field, where `inherit` means the main conversation's model.
3. `CLAUDE_CODE_SUBAGENT_MODEL`, when set to an alias or model ID.
4. The main conversation's model.

A family alias such as `opus` in steps 1 or 2 resolves to the main conversation's exact model (including `[1m]`) when that model is in the same family, so a `/model` switch reaches these subagents; an alias in `CLAUDE_CODE_SUBAGENT_MODEL` always resolves to the alias's version. Every value is checked against the organization's `availableModels` allowlist; a blocked family alias runs on the newest permitted version of that family, and other blocked values fall back to the inherited model. `CLAUDE_CODE_SUBAGENT_MODEL` alone does not move Explore or Plan. Add `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` to apply one model to every subagent, teammate and workflow agent, ignoring definitions and per-call values; forks and `context: fork` skills with `model: inherit` still use the main model. `/tasks` shows the model each running subagent uses. A subagent or teammate on a different model than the main conversation uses that model's saved effort level or its default, not the session's; a subagent with no `effort` runs at the first that applies of `CLAUDE_CODE_EFFORT_LEVEL`, the spawning subagent's effort or a turn-only level such as a skill's `effort`, then `CLAUDE_CODE_SUBAGENT_EFFORT`. Subagents inherit the session's extended-thinking setting, and their context window is sized by their own model. Model aliases and effort are covered in [[models-and-effort]].

## Tools and permissions

Every subagent loses `AskUserQuestion`, `EndConversation`, `EnterPlanMode`, `ExitPlanMode` (unless its mode is `plan`), `propose_skills`, `ScheduleWakeup`, `WaitForMcpServers` and `Workflow`, plus `Agent` at the depth limit. A background subagent keeps every MCP tool but only these built-ins: `Read`, `Grep`, `Glob`, `LSP`, `Bash`, `PowerShell`, `Edit`, `Write`, `NotebookEdit`, `WebFetch`, `WebSearch`, `TodoWrite`, `Skill`, `ToolSearch`, `EnterWorktree`, `ExitWorktree`, `Monitor`, `TaskStop`, `SendMessage`, `Artifact`, `ListPlugins`, `ListSkills`, `SearchPlugins`, `SearchSkills`, `REPL`, and `SubagentHandback` when it reports through that tool. Claude Code removes most other built-ins, whether inherited or listed in `tools`. Forks skip both filters. `tools` and `disallowedTools` accept `mcp__<server>` patterns. If nothing in `tools` resolves, the subagent fails to launch.

`Agent(worker, researcher)` in `tools` limits which types an agent can spawn, but only for an agent running as the main thread with `claude --agent`.

With `permissionMode` unset, a subagent inherits the main conversation's mode. If the main conversation is in `bypassPermissions`, `acceptEdits` or `auto`, that mode wins and the field is ignored; in auto mode the classifier also reviews the work and final report of a subagent started with the Agent tool before delivery (not an agent team teammate). In `default`, `dontAsk` or `plan`, the field applies, except that a subagent can't declare `bypassPermissions`. See [[permissions-and-modes]].

## Skills, MCP, memory and hooks

- **`skills`** injects full skill content at startup. Unlisted skills stay reachable through the Skill tool; remove `Skill` from `tools` to block that. Skills with `disable-model-invocation: true` can't be preloaded.
- **`mcpServers`** inline servers connect when the subagent starts and disconnect when the last agent using them finishes, keeping their tool descriptions out of the main context. Inline servers from a project agent file load only after you trust that folder. Managed MCP policy applies ([[mcp]]).
- **`memory`** gives a persistent directory under `~/.claude/agent-memory/<agent>/` (`user`), `.claude/agent-memory/<agent>/` (`project`, the recommended default) or `.claude/agent-memory-local/<agent>/` (`local`). The prompt includes the first 200 lines or 25KB of its `MEMORY.md`. Claude Code adds Read, Write and Edit to the subagent's tools, and they work outside the memory directory too; list one in `disallowedTools` to remove it. It does nothing when auto memory is off.
- **`hooks`** in frontmatter run only while the subagent is active, and for project agents only after you accept workspace trust. Tool-event hooks from settings, managed policy and plugins also fire inside subagents, and `SubagentStart`/`SubagentStop` match on agent type. For the built-in `web-fetch` subagent those two events run only from managed settings; match `WebFetch` in `PreToolUse`/`PostToolUse` instead. Schemas are on [[hooks]].

## Invoke explicitly

- **Natural language:** "Use the code-reviewer subagent on my changes."
- **@-mention:** `@agent-<name>` (or the `@` typeahead) tells Claude to run that subagent for one task.
- **Whole session:** `claude --agent code-reviewer`, or `"agent": "code-reviewer"` in `.claude/settings.json`. Its prompt replaces the default system prompt, and CLAUDE.md still loads. A built-in such as `Explore` also works.

## Foreground, background and forks

Claude Code chooses per spawn: subagents of an in-process teammate run in the foreground, `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1` forces the foreground, and otherwise subagents run in the background (except `web-fetch`). With fork mode on, the default in interactive sessions, Claude can't request the foreground; with it off, the default in `-p` and the SDK, Claude runs a subagent in the foreground when it needs the result. Ctrl+B backgrounds a running task, and background permission prompts surface in your main session, naming the subagent.

A **fork** inherits the whole conversation, system prompt, tools and model, and shares the parent's prompt cache, so it is cheaper than a fresh subagent when the task needs the same context. Start one with `/subtask <task>`; Claude requests the `fork` type itself when fork mode is on. `CLAUDE_CODE_FORK_SUBAGENT=1` turns fork mode on in `-p` and the SDK, and `0` turns it off everywhere. Deny `Agent(fork)` to block forks. A fork can't spawn forks.

## Nesting and limits

- Subagents can nest up to three layers below the main conversation. Set `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` to change the depth; `1` disables nesting.
- Interactively, a subagent waits for the background subagents it launched. In `-p` and the SDK it waits only for foreground nested subagents, so a late background nested result reports to the main conversation.
- Spawning fails with `Concurrent subagent limit reached` at the limit, which is at least 20 running at once. Change it with `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS`.
- Subagents auto-compact like the main conversation.
- Background subagents move a shell command to the background after 3 minutes on every provider, so the prompt cache doesn't expire while it runs.
- With "Switch models when a message is flagged" set to "Ask each time", a subagent stops instead of switching models.
- `permissions.denyInsteadOfPrompting` denies a tool call that would wait on a permission prompt, in subagents and teammates too; the turn continues.
- `CLAUDE_CODE_DISABLE_AGENT_PROGRESS_SUMMARIES=1` turns off subagent progress summaries.
- `/tasks` has an "Earlier in this session" row listing finished subagents, so you can reopen one and message it. It names the subagent behind each background command, and its header and the footer count shells, monitors, MCP calls, agents, workflows and scheduled tasks as one number.
- A subagent launched without a model stays on the model it started on when resumed, including after `/model`. A subagent resumed by a sibling's message follows the session's permission settings, so it may ask or be refused where nobody can answer. Subagents isolated in a worktree refuse some Bash git commands that can rewrite branches shared with your checkout.
- `SubagentStop` hooks fire once when a subagent finishes. Prompt and agent hooks run at most 24 at a time per session ([[hooks]]).

## Context, resume and output

A non-fork subagent starts with its system prompt, Claude's delegation message, the CLAUDE.md hierarchy including any `AGENTS.md` loaded as project instructions (except Explore, Plan, `web-fetch` and `omitClaudeMd`), a git status snapshot, preloaded skills, and a roster of other named agents it can message. It never gets your conversation history or output style, so restate rules it must follow in the delegation prompt.

To continue a finished subagent, ask Claude to resume it (via `SendMessage` to its ID or name); it keeps its full history. Transcripts live at `~/.claude/projects/{project}/{sessionId}/subagents/agent-{agentId}.jsonl` and are deleted after `cleanupPeriodDays` (30 days by default).

A subagent's result reaches the main agent under a header marking it as subagent output that carries no authority from you (background results arrive in a completion notification marked as an automated event). Claude Code also escapes text in each report that imitates harness tags and prepends a `[harness: subagent output matched instruction-shaped pattern(s):` marker line when needed. No message from any agent counts as your approval for a permission prompt.
