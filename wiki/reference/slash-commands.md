---
title: Slash Commands
type: reference
tldr: "Every built-in / command, grouped by task"
sources:
  - raw/docs/official/commands.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[cli-reference]]", "[[skills]]", "[[context-window]]", "[[sessions-and-checkpoints]]", "[[models-and-effort]]", "[[troubleshooting]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [slash-command-list, claude-commands, in-session-commands, built-in-commands]
---

# Slash Commands

Commands control Claude Code from inside a session; type `/` to list and filter them. Launch-time flags are on [[cli-reference]]; your own commands are skills ([[skills]]); MCP servers can expose prompts as commands ([[mcp]]).

## How commands behave

- **Position.** A command is recognized only at the start of a message; the text after it becomes its arguments. Skills are the exception: `/skill-a /skill-b do XYZ` loads every leading skill (up to six), each receiving the trailing text.
- **Mid-response.** A command sent while Claude is responding queues until the turn ends. Some run immediately, such as `/status`, `/tasks` and `/usage`; in fullscreen rendering, dialogs such as `/theme` and `/help` open immediately too.
- **Availability.** Platform, plan, provider and policy decide which commands appear. An unmatched name returns `Unknown command` in an interactive terminal; in `-p` runs, the SDK, the Desktop Code tab, the VS Code chat panel, cloud sessions and routines it reaches Claude as a prompt, with a note and the commands available there, unless it names a built-in that can't run in that session. An unavailable command returns `Unknown command` or a message saying why it is unavailable, as the cloud-session commands do when `allow_remote_sessions` is off.
- **Menu matching.** The top suggestion is highlighted only when your letters match a name or alias from the start of the name or of a word in it, ignoring `:`, `_` and `-`: `/adddir` highlights `/add-dir`, `/new` highlights `/clear`. After a typo nothing is highlighted and `Enter` submits your text as typed.
- **Hidden commands** such as `/heapdump` appear only once you type the full name.

**(S)** marks a bundled skill, **(W)** a bundled workflow fanning work across background subagents. `<arg>` is required, `[arg]` optional.

## Session and context

| Command | Purpose |
| :--- | :--- |
| `/clear [name]` | New conversation with empty context; the name labels the previous one in `/resume`. Aliases `/reset`, `/new` |
| `/compact [instructions]` | Summarize the conversation to free context, with optional focus |
| `/autocompact [auto\|<tokens>]` | Set how full the window gets before auto-compaction (e.g. `500k`); saved to user settings |
| `/context [all]` | Colored grid of context usage with optimization suggestions; `all` expands the breakdown |
| `/resume [session]` | Resume by ID or name, or open the picker (background sessions marked `bg`). Alias `/continue` |
| `/branch [name]` | Branch the conversation here and switch into it; the original stays in `/resume` |
| `/fork [prompt]` | Copy the conversation into a new background session and keep working here |
| `/subtask <task>` | Spawn a forked subagent that inherits the conversation; its result returns here |
| `/rewind` | Roll code and/or conversation back to a checkpoint, or summarize from a message. Aliases `/checkpoint`, `/undo` |
| `/rename [name]` | Rename the session (auto-generates a name when omitted) |
| `/btw [question]`, `/recap` | Side question that doesn't enter the conversation history; one-line summary of the session |
| `/goal [condition\|clear]` | Set a completion condition and keep working across turns until an evaluator says it holds; `clear` drops it — [[prompting-and-workflows]] |
| `/cd <path>` | Move the session to another working directory, keeping the conversation |
| `/add-dir <path>` | Add a working directory for file access |
| `/copy [N]` | Copy the Nth-latest response; picker for code blocks, `w` writes to a file |
| `/export [filename]` | Export the conversation as plain text; with a filename, v2.1.327+ refuses one that already exists |
| `/exit` | Exit; in an attached background session, detach. Alias `/quit` |

Context management is on [[context-window]]; resuming and rewinding on [[sessions-and-checkpoints]].

## Model, effort, planning

| Command | Purpose |
| :--- | :--- |
| `/model [model]` | Switch model and save it as the default; in the picker press `s` for this session only, left/right arrows adjust effort |
| `/effort [level\|auto\|status]` | `low` to `xhigh`, `max`, `ultracode`, or `auto`; `max` and `ultracode` apply to the session only |
| `/fast [on\|off]` | Toggle fast mode |
| `/advisor [model\|off]` | Enable or disable the advisor tool (`fable`, `opus`, `sonnet`, or a model ID) |
| `/plan [description]` | Enter plan mode, optionally starting on a task |

See [[models-and-effort]].

## Permissions, settings, project setup

| Command | Purpose |
| :--- | :--- |
| `/permissions` | Allow, ask and deny rules by scope, working directories, recent auto mode denials, and an **Auto mode** tab for classifier rules. Alias `/allowed-tools` |
| `/auto-mode-setup` | Draft `autoMode.environment` entries from your project and recent sessions into user settings; also on Enterprise and Console API keys (v2.1.283+) |
| `/sandbox` | Toggle sandbox mode on supported platforms |
| `/config [key=value ...]` | Open settings, or set keys directly (`/config theme=dark`); `/config --help` lists keys. Alias `/settings` |
| `/status` | Status tab: version, model, account, connectivity, auto mode server, ignored telemetry variables |
| `/init` | Generate a starter `CLAUDE.md`; `CLAUDE_CODE_NEW_INIT=1` gives an interactive flow covering skills, hooks and memory files |
| `/memory` | Edit `CLAUDE.md` files, toggle and view auto memory |
| `/import [codex\|gemini\|cursor] [--dry-run] [--yes]` | Import instruction files, MCP servers, commands, subagents and skills from OpenAI Codex, Gemini CLI or Cursor |
| `/update-config [request]` | (S) Describe a settings change (allow a command, set an env var, add a hook) and Claude edits the matching `settings.json` |
| `/hooks` | View hook configurations |
| `/keybindings` | Open your keybindings file |
| `/privacy-settings` | View and update privacy settings, or get a link to them on claude.ai (Pro, Max and Ultra) |

See [[permissions-and-modes]], [[settings]] and [[claude-md-and-memory]].

## Skills, plugins, MCP, agents

| Command | Purpose |
| :--- | :--- |
| `/skills`, `/reload-skills` | List skills — type to filter, `t` sorts by tokens, `Space`/`Enter` cycles visibility; re-scan skill and command directories without restarting |
| `/skill-doctor` | Per-skill context cost and usage, to find skills to turn off |
| `/plugin [subcommand]` | Plugin menu, or `list`, `install`, `enable`, `disable` directly; `/plugin install <name>@<marketplace>` installs at user scope at once (v2.1.339+) |
| `/reload-plugins [--force]` | Apply plugin changes without restarting; `--force` accepts a prompt-cache reset |
| `/mcp [(reconnect\|enable\|disable) (<server>\|all)]` | Manage MCP connections and OAuth; with `-p` and no argument, prints a text summary of server status |
| `/agents` | Not in the menu; typed, it points you to asking Claude or editing `.claude/agents/` |
| `/list-agents` | Subagents, teammates and sessions Claude can message. Alias `/peers` |
| `/workflows` | Watch, pause, resume or save workflows |
| `/workflow-authoring` | (S) Reference for writing dynamic workflow scripts |
| `/fewer-permission-prompts` | (S) Scan transcripts and add a read-only allowlist to project `.claude/settings.json` |

## Parallel, background, scheduled, cloud

| Command | Purpose |
| :--- | :--- |
| `/tasks` | Background work in this session, including finished subagents. Alias `/bashes` |
| `/background [prompt]` | Detach the session as a background agent. Alias `/bg` |
| `/stop` | Stop the attached background session (transcript and worktree kept) |
| `/batch <instruction>` | (S) Split a large change into 5 to 30 units, each run by a background subagent in its own worktree (git or a `WorktreeCreate` hook), which publishes its change |
| `/loop [interval] [prompt]` | (S) Repeat a prompt while the session stays open; omit the interval to let Claude self-pace. Alias `/proactive` |
| `/schedule [description]` | Create, update, list or run cloud routines. Alias `/routines` |
| `/deep-research <question>` | (W) Fan out web searches, cross-check sources, write a cited report |
| `/teleport` | Pull a cloud session into this terminal. Alias `/tp` |
| `/remote-control` | Make this session available through Remote Control. Alias `/rc` |
| `/remote-env` | Default cloud environment for CLI-started cloud sessions |
| `/autofix-pr [prompt]` | Cloud session watching this branch's PR that pushes fixes for CI failures and review comments |
| `/desktop` | Continue in the Desktop app; needs a Claude subscription, platform minimums are in the Desktop docs. Alias `/app` |

See [[worktrees-and-background-work]], [[workflows]] and [[routines-and-scheduling]].

## Review and shipping

| Command | Purpose |
| :--- | :--- |
| `/diff` | Review working-tree changes, including Claude's edits |
| `/code-review [low\|medium\|high\|xhigh\|max\|ultra] [--fix] [--comment] [--max-findings <n>\|all] [pr#\|branch\|path]` | (S) Find correctness bugs; `--fix` applies them, `--comment` posts to the PR or MR, `ultra` runs a cloud review. Alias `/review` |
| `/ultrareview [PR or branch]` | Alias of `/code-review ultra` |
| `/simplify [target]` | (S) Four parallel agents review reuse, simplification, efficiency and abstraction, then apply fixes |
| `/security-review` | Review the branch diff against origin's default branch for vulnerabilities (needs an `origin` remote) |
| `/verify` | (S) Build, run and observe the app to confirm a change works |
| `/run` | (S) Launch and drive the app |
| `/run-skill-generator` | (S) Write a per-project skill teaching `/run` and `/verify` to launch the app |
| `/ship [level] [pr] [+bot]` | (S) Commit and push, open a PR if the branch has none, review the change, then watch the PR in this session and push fixes for feedback and failing checks; `/ship stop` ends the watch. `/ship:review` aliases `/code-review` |
| `/steward [pr] [+bot]` | (S) Watch your open PR and push fixes for feedback and failing checks, without `/ship`'s review; `/steward stop` ends it. Alias `/ship:steward` |
| `/claude-approvals [what to change or explain]` | (S) Edit, explain or tune a Claude Approvals policy file or classifier (v2.1.331+; needs feature-flag fetching) |
| `/eval-builder [question]` | (S) Test `/code-review` on your repository's past bugs and tune `REVIEW.md`, or test a Claude Approvals custom classifier (needs a Claude subscription sign-in, v2.1.346+ and feature-flag fetching) |
| `/install-github-app` | Install the Claude GitHub App, optionally with Actions workflows |

See [[ci-cd-and-code-review]].

## Diagnostics and feedback

| Command | Purpose |
| :--- | :--- |
| `/doctor` | (S) Setup checkup that diagnoses and can fix installation, settings, unused extensions, slow hooks and oversized `CLAUDE.md`. Alias `/checkup` |
| `/debug [description]` | (S) Turn on debug logging and analyze the session log |
| `/heapdump` | (Hidden) Write a heap snapshot and memory breakdown |
| `/feedback [report]` | Send product feedback; with no argument, opens the queue of Claude-drafted reports where available |
| `/bug [report]` | Report a bug or share the conversation after a consent screen; first-party sign-ins send to Anthropic, otherwise a local archive under `~/.claude/feedback-bundles/` is written for you to forward. Alias `/share` |
| `/insights` | HTML report analyzing your recent sessions, with an estimate of the permission prompts auto mode could have handled |
| `/changelog` | Browse and search the release notes for each version (v2.1.345+). Alias `/release-notes` |

See [[troubleshooting]].

## Account, usage, providers

| Command | Purpose |
| :--- | :--- |
| `/login`, `/logout` | Sign in to or out of your Anthropic account |
| `/usage` | Session cost, plan limits and activity. Aliases `/cost`, `/stats` |
| `/usage-credits` | Configure usage credits, or request them from an admin |
| `/rate-limit-options` | Options when a claude.ai limit blocks a request; listed in `/help` for claude.ai subscribers |
| `/upgrade` | Open the plan upgrade page |
| `/passes` | Share a free week of Claude Code (eligible accounts) |
| `/setup-bedrock` | (Hidden until `CLAUDE_CODE_USE_BEDROCK=1`) Amazon Bedrock setup wizard |
| `/setup-vertex` | (Hidden until `CLAUDE_CODE_USE_VERTEX=1`) Google Cloud's Agent Platform setup wizard |

See [[costs-and-usage]].

## Interface

| Command | Purpose |
| :--- | :--- |
| `/theme`, `/color [color\|default]` | Color theme, including `auto`, daltonized, ANSI and custom themes; prompt bar color for this session |
| `/output-style [style]` | List output styles or switch to one, e.g. `/output-style concise` |
| `/tui [classic\|fullscreen]` | Switch renderer and relaunch; `default`, or `classic` on v2.1.327+, selects the classic renderer |
| `/focus` | Toggle the focus view (last prompt, one-line tool summary, final response). In the terminal needs fullscreen and persists across sessions (`viewMode` overrides); from a Remote Control client it lasts for the current session only (v2.1.281+) |
| `/scroll-speed` | Mouse-wheel scroll speed (fullscreen only) |
| `/output-style [style]` | List output styles or switch, e.g. `/output-style concise` |
| `/statusline` | Configure the status line |
| `/color [color\|default]` | Prompt bar color for this session |
| `/terminal-setup` | Install a Shift+Enter newline binding and terminal fixes |
| `/voice [hold\|tap\|off]` | Voice dictation |
| `/powerup` | Interactive feature lessons |

See [[interface]].

## Integrations, design, misc

| Command | Purpose |
| :--- | :--- |
| `/ide` | Manage IDE integrations |
| `/chrome` | Claude in Chrome settings |
| `/claude-in-chrome [task]` | (S) Carry out a task in your browser, such as testing a page, filling a form or reading console logs; available when Chrome integration is on, for example `claude --chrome` |
| `/install-slack-app` | Install the Claude Slack app |
| `/web-setup` | Connect GitHub for cloud sessions using local `gh` credentials |
| `/artifacts` | List (this session's first), attach, open or copy links to your artifacts; the `⧉` footer pill opens it |
| `/slides [brief]` | (S) New Claude Slides presentation artifact from your brief (v2.1.265+; needs artifacts and the Slides template) |
| `/artifact-capabilities`, `/artifact-diagramming` | (S) Load the reference for runtime capabilities a published artifact can use (connectors, file download); load diagramming guidance with inline SVG that reads in light and dark themes; offered in some sessions that have artifacts (`/artifact-diagramming` v2.1.221+) |
| `/access` | Read-only list of the verification programs your account is in, such as the Cyber Verification Program; needs a Claude subscription and v2.1.334+ |
| `/motion [brief]` | (S) New Claude Motion animation artifact from your brief (v2.1.323+; Desktop app local sessions and cloud sessions; Team or Enterprise with the Motion template) |
| `/whiteboard [brief]` | (S) New Claude Whiteboards artifact from your brief (v2.1.323+; needs artifacts and the Whiteboards template) |
| `/design [brief]` | (S) Draft artboards on a canvas artifact you can edit, export or implement ([[artifacts]]) |
| `/design-sync [hint]`, `/design-login` | (S) Publish your repo's React design system to claude.ai as a Design System artifact (v2.1.329+ and a session meeting the artifact requirements; otherwise it stops or uploads to standalone claude.ai/design); authorize design-system access |
| `/dataviz [request]` | (S) Chart and dashboard design guidance |
| `/claude-api [subcommand]` | (S) Claude API and Managed Agents reference, with subcommands such as `migrate`, `prompt-audit`, `harness-audit`, `latency-optimize`, `api-version` and `managed-agents-secure` |
| `/plugin-authoring` | Load the reference Claude works from to write a mod; from a built-in plugin you can turn off in `/plugin` (v2.1.287+) |
| `/restart` | Restart Claude Code and resume this session to apply an installed update; Pro, Max or Ultra on a native macOS or Linux install, not WSL (v2.1.288+). Alias `/update` |
| `/team-onboarding` | Onboarding guide from your last 30 days |
| `/mobile` | Mobile app QR code. Aliases `/ios`, `/android` |
| `/stickers`, `/radio` | Order stickers; open Claude FM in the browser |

Replacements: for `/pr-comments`, ask Claude to read the PR comments; for `/vim`, `/config` → Editor mode; for `/ultraplan`, plan mode.
