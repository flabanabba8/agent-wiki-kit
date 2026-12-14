---
title: The Context Window
type: reference
tldr: "What fills context, compaction, caching"
sources:
  - raw/docs/changelog-2.1.339-to-2.1.341.md
  - raw/docs/official/context-window.md
  - raw/docs/official/how-claude-code-works.md
  - raw/docs/official/prompt-caching.md
  - raw/docs/official/model-config.md
  - raw/docs/official/features-overview.md
  - raw/docs/official/best-practices.md
  - raw/docs/official/commands.md
  - raw/docs/official/interactive-mode.md
  - raw/docs/official/troubleshooting.md
  - raw/articles/opus-5-5-longer-coding-sessions.md
  - raw/articles/what-a-task-costs-on-opus-5-5.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/official/settings-reference.md
  - raw/docs/official/env-vars.md
related: ["[[claude-md-and-memory]]", "[[costs-and-usage]]", "[[subagents]]", "[[models-and-effort]]", "[[context-engineering]]"]
created: 2026-09-15
updated: 2026-12-10
confidence: high
last_verified: 2026-12-10
aliases: [compaction, auto-compact, prompt-caching, context-management, slash-context, session-length, cache-hit-rate]
valid_until: 2027-03-15
---

# The Context Window

The context window is everything Claude knows about the session: the system prompt, your instructions, every file it reads, command output, its own replies, and content that never appears in your terminal. As it fills, Claude Code compacts automatically, so a full window doesn't end the session, but a focused context still gives better answers and costs less, and detailed instructions from early on can be lost in a summary. For how to work within this limit day to day, see [[prompting-and-workflows]]. For the research background, see [[context-engineering]].

## Sessions are getting longer

Anthropic's aggregate Claude Code data for March to September 2026 shows prompts per session holding steady while each prompt does more: Claude works 3.3x longer per prompt with over 40% more model calls and 68% fewer interruptions, and context per request has grown 2.6x. The input-to-output token ratio stands at 324:1 (189:1 in March), and developers are about twice as likely to have a tool server connected or use a skill. So keep context necessary and read from cache as much as possible. Input that misses the cache has fallen by more than half over the same period, because Claude Code keeps the cache through login refreshes, mid-conversation instructions and on-demand tool loading.

## What fills it

**Before you type anything:**

- The system prompt, with core instructions and tool definitions
- Environment info: working directory, platform, shell, and OS version, plus a separate git snapshot (branch, status, recent commits)
- Auto memory (the first 200 lines or 25KB of `MEMORY.md`), `~/.claude/CLAUDE.md`, the project CLAUDE.md or AGENTS.md, and unscoped rules ([[claude-md-and-memory]])
- MCP tool **names** only. Full schemas stay deferred and load on demand through tool search ([[mcp]])
- Skill descriptions. Skills with `disable-model-invocation: true` aren't listed until you invoke them ([[skills]])
- Anything your setup adds, such as an output style or `--append-system-prompt` text

**As Claude works:** every file read and command output. Path-scoped rules and nested CLAUDE.md files load when a matching file is read. Hook output is added when a hook returns context.

| Feature | When it loads | Context cost |
|---|---|---|
| CLAUDE.md | Session start | Content, every request |
| Skills | Descriptions at start, body when used | Low until used. Zero for user-only skills |
| MCP servers | Names at start, schemas when used | Low until a tool is used |
| Code intelligence | After edits and on lookup | Low, and often replaces broad file reads |
| Subagents | When spawned | Isolated. Only a summary returns |
| Hooks | On trigger | Zero unless they return context |

## See what's using it

- `/context` shows a colored grid of current usage by category, with suggestions about context-heavy tools and memory bloat. It lists which CLAUDE.md and memory files loaded. Its total includes messages added since the last response, so it can read higher than the status line. `/context all` expands the per-item breakdown, including tokens per MCP tool.
- A custom status line can track usage continuously ([[interface]]).
- `/doctor` flags unused skills, MCP servers, and plugins against their context cost.

## Keep it lean

| Technique | How |
|---|---|
| Clear between tasks | `/clear` starts a new conversation with empty context. The old one stays reachable through `/resume` |
| Delegate big reads | "use a subagent to investigate X". The subagent's tool calls stay in its own window and only a summary comes back ([[subagents]]) |
| Side questions | `/btw what was the name of that config file again?` The answer never enters history |
| Hide manual skills | `disable-model-invocation: true`, or `skillOverrides` for skills you didn't write |
| Durable rules in CLAUDE.md | Instructions given only in chat can be lost to compaction |

Token-cost tactics such as model choice and preprocessing hooks are covered in [[costs-and-usage]].

## Compaction

As the conversation nears the auto-compact window, Claude Code **first clears older tool outputs, then summarizes the conversation**. A full window doesn't end the session. Your requests and key code snippets are kept, but detailed instructions from early on can be lost. If the summarization request is refused, it retries on a fallback model; a session dominated by one very large first prompt has that prompt summarized on its own.

### When auto-compaction runs

By default, compaction runs when the conversation reaches the model's context limit, with these exceptions:

- Models running with a native 1M window (the Fable models, Sonnet 5 and later, Haiku 5.5, and Opus 4.7 and later) use the `auto` window, which is 400K, so they compact near 400K tokens (about 367K). `/autocompact 1M` uses the full window and compacts at about 967K. A few sessions run past 400K on `auto`: a very large system prompt, tools and instruction files (over about 180K tokens per request), resuming a conversation already past 400K, scheduled tasks and self-hosted sessions, and Claude Code before v2.1.334.
- Sonnet 4.6 and Opus 4.6 without extended context compact at the 200K boundary. So do native-1M models when `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` is set.
- Cloud sessions can compact before these thresholds.
- An unrecognized model ID, such as a gateway alias, compacts at the window Claude Code assumes for it (a warning names it). If that is wrong, run `/autocompact` to compact earlier, or set `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` to keep 200K. To declare the real window, set `CLAUDE_CODE_MAX_CONTEXT_TOKENS`. It takes effect on its own for an unrecognized ID without `[1m]` (including `claude-` IDs such as `claude-sonnet-latest`, v2.1.324 or later) and for a recognized ID only together with `DISABLE_COMPACT`.

Extended-context availability and `[1m]` variants are in [[models-and-effort]].

**Set the window yourself** anywhere from 100K to 1M tokens (capped at the model's window):

| Where | How | Notes |
|---|---|---|
| Saved setting | `/autocompact 500k` (or `200000`, `1M`, `200`). `/autocompact auto` resets | Saves the size for the current model under `modelSettings` in user settings (the `autoCompactWindow` key sets one window for every model). A higher-priority scope such as managed settings can override it |
| One launch | `claude --autocompact 500k` | Not preempted by managed settings |
| Scripts and cloud | `CLAUDE_CODE_AUTO_COMPACT_WINDOW=500000` | Beats everything else. `k` and `M` suffixes such as `200k` need v2.1.304 or later |

### Idle compaction

A conversation of 200K+ tokens left idle for about an hour is compacted before its one-hour prompt cache expires, so your next message sends a summary instead of reprocessing everything. It runs in the terminal, the VS Code chat panel and the desktop app's Code tab (sessions on your machine or over SSH), and only while auto-compaction is on and the conversation is on the one-hour cache TTL. Turn it off with `"idleCompaction": false` or the **Idle compaction** row in `/config` (v2.1.302 or later); `DISABLE_AUTO_COMPACT` turns it off too. `CLAUDE_CODE_IDLE_COMPACT_MIN_TOKENS` changes the 200K minimum (floor 100000). The setting needs v2.1.290 or later.

### Compact on your terms

- `/compact focus on the auth bug fix` sets what the summary keeps. Run it at natural breaks, and before you step away rather than after. Mid-debugging, a summary can drop the one log line that mattered.
- **Economics on Opus 5.5:** compacting at 150K costs about \$0.25 (reading the conversation, a few thousand output tokens of summary, a new cache write) and saves about \$0.025 in reads per later turn, so it pays back in about ten turns. Compacting just before you finish costs more than it saves.
- A "Compact Instructions" section in CLAUDE.md steers every compaction.
- `/compact`, auto-compact and `/rewind` write the summary directly, without a draft first.
- `/rewind` → select a message → **Summarize from here** (condense later messages, keep earlier ones) or **Summarize up to here** (condense earlier messages, keep recent ones) ([[sessions-and-checkpoints]]).
- To abandon a dead end entirely, `/rewind` instead of compacting. Rewinding truncates back to a prefix that's already cached.

### What survives compaction

| Content | After compaction |
|---|---|
| System prompt, output style | Still apply |
| Project-root CLAUDE.md, unscoped rules, auto memory | Re-injected from disk |
| Git status snapshot | Read fresh from the repository |
| The plan written in plan mode | Re-injected from disk |
| Path-scoped rules, nested CLAUDE.md | Summarized away; reload when Claude next reads a matching file. Drop `paths:` or move a rule to the root CLAUDE.md to keep it |
| Files read or edited | Up to five re-read, most recently modified first. Files over 5,000 tokens come back as a path reference only |
| Invoked skill bodies | Re-injected, capped at 5,000 tokens per skill and 25,000 total, oldest dropped first. Truncation keeps the top of `SKILL.md` |
| Skill description listing | Rebuilt from your current skills and re-injected (v2.1.304 or later). `/reload-skills` re-sends the full list |
| Background commands and subagents | Keep running. Claude is reminded they exist |
| Context added by earlier hooks | Summarized with the conversation |
| SessionStart hooks matching `compact` | Run again, and their output is added ([[hooks]]) |

### Thrashing

If one file or tool output refills the window right after every summary, Claude Code stops after a few attempts with `Autocompact is thrashing: the context refilled to the limit...`. To recover, read the file in chunks or line ranges, run `/compact keep only the plan and the diff`, move the work into a subagent, or `/clear`.

## Prompt caching

Every turn re-sends the full context. Prompt caching keeps that affordable: the API matches the **prefix** of each request against recently processed content and bills re-read tokens at the cached rate, a small fraction of the input rate (a twentieth on Opus 5.5; prices in [[claude-models]]). The match is exact, so a change anywhere in the prefix recomputes everything after it. Claude Code manages caching automatically and orders requests so stable content comes first:

| Layer | Content | Changes when |
|---|---|---|
| System prompt | Core instructions, tool definitions | The loaded tool definitions change |
| Project context | CLAUDE.md, auto memory, unscoped rules | Session start, `/clear`, `/compact` |
| Conversation | Messages, responses, tool results | Every turn |

**Invalidates the cache** (one slower, more expensive turn):

- Switching models with `/model`. Each model has its own cache, and the `opusplan` plan-mode toggle and automatic model fallback (Fable models, Opus 5.5, Sonnet 5.5, Opus 5) count as switches
- Changing effort level, except on Fable 5.1 and later, Opus 5.5, Sonnet 5.5 and Haiku 5.5 with an API key or subscription, where it keeps the cache so you can raise effort for one hard step and lower it again. On Bedrock, Google Cloud's Agent Platform or a Claude apps gateway it still clears the cache
- Thinking mode or thinking display changes
- Fast mode has its own cache: the first time you turn it on in a conversation the next request reads everything uncached, and later toggles (including automatic fallback to standard speed) read uncached whatever the other speed lacks. Turn it on at the start of a session
- MCP server or plugin changes when tool search is off or unavailable and tools load upfront. With deferred tools (the default) the first request's tool list is kept all conversation, so a server connecting mid-session leaves the cache alone
- Denying a whole tool when tool search is off
- Compacting, which rebuilds the conversation layer
- Accumulating enough images that the oldest get dropped
- The first session after a Claude Code upgrade

**Keeps the cache:** editing repo files (Claude gets a change notice), editing CLAUDE.md mid-session (the edit doesn't apply until `/clear`, `/compact`, or restart), changing permission mode, changing output style, invoking skills and commands, `/recap`, `/rewind`, and spawning subagents. A fork reads the parent's cache.

**Tip:** choose the model at the start of a session rather than switching midway, connect MCP servers before work starts, and save `/compact` for breaks between tasks.

### Cache lifetime

The cache expires after inactivity, so the first turn after a break is slower and pays the cache-write price on the whole conversation. On Opus 5.5 at 120K tokens of context, a five-minute write costs about \$0.60 against about \$0.02 for a read, so on an API key a six-minute pause turns the next read into a write; a one-hour write costs about \$0.96. Set the one-hour lifetime for long sessions on an API key or cloud provider.

| Request bucket | Subscription, within plan usage | Usage credits, API key, or cloud provider |
|---|---|---|
| Main conversation | 1 hour | 5 minutes |
| Subagents, workflows, compaction, titles | 5 minutes (a few server-controlled helpers get 1 hour) | 5 minutes |

- Override the main conversation with `promptCacheTtl` or `CLAUDE_CODE_PROMPT_CACHE_TTL`, and everything else with `subagentPromptCacheTtl` or `CLAUDE_CODE_SUBAGENT_PROMPT_CACHE_TTL`. Each accepts `5m` or `1h`. `/btw` follows `promptCacheTtl`, not `subagentPromptCacheTtl`. 1-hour cache writes bill at a higher rate.
- `FORCE_PROMPT_CACHING_5M=1` forces 5 minutes everywhere. `ENABLE_PROMPT_CACHING_1H=1` requests 1 hour for both buckets.
- The cache is effectively scoped to one machine and directory, so separate worktrees don't share it.

### Check and disable

- `/usage` shows a `Prompt cache (main)` line with hit ratio, misses, warm or cold state, and often the likely cause of the last miss. A status line can read the `prompt_cache` object. If `cache_creation_input_tokens` stays high turn after turn, something in the prefix keeps changing.
- To disable caching for debugging, set `DISABLE_PROMPT_CACHING=1`, or `DISABLE_PROMPT_CACHING_HAIKU`, `_SONNET`, `_OPUS`, or `_FABLE` for one model family. The Haiku, Sonnet and Opus variants apply to the model the alias resolves to, not to other versions you pin; use `DISABLE_PROMPT_CACHING` for those.
