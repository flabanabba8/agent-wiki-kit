---
title: Skills
type: reference
tldr: "SKILL.md format, frontmatter, scopes, invocation"
sources:
  - raw/docs/official/skills.md
  - raw/docs/official/commands.md
  - raw/docs/official/features-overview.md
  - raw/docs/official/sub-agents.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[subagents]]", "[[plugins]]", "[[hooks]]", "[[claude-md-and-memory]]", "[[slash-commands]]", "[[agent-standards]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [skill-md, custom-slash-commands, skill-frontmatter, bundled-skills]
---

# Skills

A skill is a `SKILL.md` file of instructions. Claude loads it when its description matches the task, or you run it with `/skill-name`; until then only its name and description sit in context.

Custom commands and skills are one mechanism: `.claude/commands/deploy.md` and `.claude/skills/deploy/SKILL.md` both create `/deploy`. Skills follow the Agent Skills open standard ([[agent-standards]]) with Claude Code extensions.

**Use a skill** for a playbook you keep pasting; use [[hooks]] for what must always happen, and [[subagents]] for context isolation.

## Create a skill

```bash
mkdir -p ~/.claude/skills/summarize-changes
```

```yaml
---
description: Summarizes uncommitted changes and flags anything risky. Use when the user asks what changed or wants a commit message.
---

## Current changes

!`git diff HEAD`

## Instructions

Summarize the changes above in two or three bullets, then list risks.
```

The directory name becomes the command (`/summarize-changes`).

A skill directory can hold supporting files (`reference.md`, `scripts/helper.py`); reference them from `SKILL.md`, and keep `SKILL.md` under 500 lines.

## Where skills load

| Location | Path | Loads in |
| :-- | :-- | :-- |
| Enterprise | `.claude/skills/<skill-name>/SKILL.md` in the managed settings directory | All users on machines where it is deployed |
| Personal | `~/.claude/skills/<skill-name>/SKILL.md` | Your projects on this machine, not Cowork or cloud sessions |
| Project | `.claude/skills/<skill-name>/SKILL.md` | Sessions in this repository |
| Nested | `<subdir>/.claude/skills/<skill-name>/SKILL.md` | Sessions started in or below `<subdir>`, or once Claude touches a file there |
| Additional directory | `.claude/skills/` inside a `--add-dir` directory | That session |
| Plugin | `<plugin>/skills/<skill-name>/SKILL.md` | Wherever the plugin is enabled, as `/plugin-name:skill-name` |
| claude.ai account | Skills enabled in claude.ai settings | Cowork, cloud, and terminal sessions signed in with that account |

- Project skills load from the start directory and every parent up to the repository root (in a linked worktree, the worktree root; if it has no `.claude/skills`, the main checkout's skills load). `/add-dir` with a subdirectory path loads its nested skills early.
- Skill folders may be symlinks. The folder name `synced` is reserved.
- Files in `.claude/commands/` support the same frontmatter except `name` and `paths`.
- A skill folder containing `.claude-plugin/plugin.json` loads as a plugin named `<name>@skills-dir` ([[plugins]]).
- Edits to `SKILL.md` under the watched skill directories apply in the running session. If a new skill doesn't appear, run `/reload-skills`.
- Cloud sessions and routines don't read `~/.claude/skills/`; enable the skill on your claude.ai account or commit it.
- Account skills sync into terminal sessions signed in with that account: they download to `~/.claude/skills/synced/` at start, refresh about every 10 minutes without a restart, are listed under `claude.ai sync` in `/skills`, and their `!` commands can run under the usual permission checks (`disableSkillShellExecution` stops them). A few Anthropic skills such as `pdf` and `xlsx` always sync. Automatic sync needs a claude.ai `/login` and feature-flag fetching; with only `DISABLE_TELEMETRY` or `DO_NOT_TRACK` set (v2.1.341+) it still syncs, but not if `ANTHROPIC_BASE_URL` also points at a non-Anthropic host. It is off when a profile or federation credential ranks above the login or `ANTHROPIC_AUTH_TOKEN`, `CLAUDE_CODE_OAUTH_TOKEN` or `apiKeyHelper` is set. With or without `CLAUDE_CODE_SYNC_SKILLS`, terminal sessions don't sync with only `CLAUDE_CODE_OAUTH_TOKEN` and no account in `~/.claude.json`, with no claude.ai credential (such as an API key only), through a Claude apps gateway, on a third-party provider such as Bedrock, with `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, in `--bare` or `--safe-mode`, with a `--setting-sources` list that omits `user`, or when managed settings lock skills to plugin sources. `CLAUDE_CODE_SYNC_SKILLS=1` makes a non-interactive run wait for the download; `syncClaudeAiSkills: false` (user or managed settings) stops downloading. An organization that turns off the **Plugins and skills** setting on claude.ai stops syncing for everyone: the downloaded skills stop loading and move to `~/.claude/skills/.trash/`.

- Nested skill loading: with the Bash sandbox on, skills in `.claude/skills` folders below the starting folder load only if you start Claude Code there or `/cd` there. Skills in a `--add-dir` folder whose name another skill holds are offered as `<folder>:<name>`. A skill or command whose file or folder name has hidden, direction-changing or blank-like characters, `<` or `>` isn't offered until renamed, and such a `name:` is ignored.
- Scheduled tasks and `/loop` ask before running a skill that declares `allowed-tools` or hooks; add `Skill(name)` to `permissions.allow` to run it unattended.
- After compaction the skill list is sent to Claude again; `/reload-skills` re-sends the full list (how to get skills back after compaction) and otherwise only new or changed skills.

**Name clashes.** Enterprise beats personal, and personal beats project. Your skill replaces a bundled skill of the same name unless Claude Code reserves the name, but not its aliases (a project `doctor` skill replaces `/doctor`; `/checkup` still runs the bundled one). Reserved: `ship`, `ship-local` and `steward`: where `/ship` is available, the bundled `/ship` or `/steward` runs and yours isn't loaded. A skill beats a `.claude/commands/` file. Plugin skills are namespaced, so both load. With a root `deploy` and a nested one in `apps/web/`, `/deploy` runs the root skill and `/apps/web:deploy` runs the nested one. `anthropic-skills` and names starting `anthropic-skills:` are reserved for synced skills; a skill, command or saved workflow using one outside a plugin doesn't load. A synced claude.ai skill shows and runs by its short name unless another command uses it; then it runs only as `/anthropic-skills:<name>`.

## Frontmatter reference

A skill, command or agent from a project or plugin does not load if its frontmatter is over 64 KB; `/status` names the file. All fields are optional; `description` is recommended. Claude Code reads frontmatter only when the opening `---` is the file's first line, and silently ignores unknown field names (hyphens must match). Boolean fields accept `true`/`false`, `yes`/`no`, `on`/`off` and `1`/`0`.

| Field | Description |
| :-- | :-- |
| `name` | Display name in listings; defaults to the directory name, which still sets the command except in plugin skills, where `name` sets the last segment |
| `description` | What the skill does and when to use it. Claude matches on it. Falls back to the first non-empty body line |
| `when_to_use` | Trigger phrases or example requests, appended to `description`. The combined text is truncated at 1,536 characters in the listing |
| `argument-hint` | Autocomplete hint, such as `[issue-number]` |
| `arguments` | Named positional arguments for `$name` substitution. Space-separated string or YAML list |
| `disable-model-invocation` | `true` keeps the skill out of Claude's context and blocks subagent preloading. Default `false` |
| `user-invocable` | `false` hides the skill from the `/` menu and stops `/name` from running it; Claude can still invoke it. Default `true` |
| `allowed-tools` | Tools Claude may temporarily use without prompting once the skill is invoked. In the main conversation the grant clears when you send a message after the invoking turn ends. Auto mode's classifier can still block a listed Bash or PowerShell command. String or YAML list |
| `disallowed-tools` | Tools removed from Claude's pool while the skill is active. In the main conversation it applies during the turn in which you or Claude invoke the skill |
| `model` | Model for the turn when you run the skill with `/name`; any `/model` value or `inherit`. When Claude runs the skill, the session keeps its model, as it can in plan mode, auto mode or under model restrictions. With `context: fork`, sets the forked subagent's per-invocation model |
| `effort` | `low`, `medium`, `high`, `xhigh` or `max`; overrides the session level |
| `context` | `fork` runs the skill in a subagent |
| `agent` | Subagent type used with `context: fork`. Default `general-purpose` |
| `background` | With `context: fork`, `false` waits for the result in the invoking turn. Default `true` |
| `hooks` | Hooks registered on invocation, kept for the rest of the session. `once: true` removes one after its first successful run |
| `paths` | Globs that limit automatic loading to matching files, in the same format as path-specific rules. Relative to your primary working directory; Claude's current directory is used instead for subagents, outside a Git repository, or after a `cd` into a directory outside the primary one or into a nested repository or worktree. Files outside it don't match. For a sibling worktree, start Claude Code there or `/cd` there (with `/add-dir`, also have Claude `cd` there) |
| `shell` | `bash` or `powershell` for `!` commands. Defaults to `bash`, or `powershell` on Windows without Git Bash |
| `metadata`, `license`, `compatibility` | Accepted and ignored (`compatibility` up to 500 characters) |

claude.ai uploads and the Skills API accept only `name`, `description`, `license`, `compatibility`, `metadata` and `allowed-tools`; other keys are errors.

## Control who invokes a skill

| Frontmatter | You can invoke | Claude can invoke | In context |
| :-- | :-- | :-- | :-- |
| (default) | Yes | Yes | Description always; full skill when invoked |
| `disable-model-invocation: true` | Yes | No | Nothing until you invoke it |
| `user-invocable: false` | No | Yes | Description always; full skill when invoked |

Permission rules also gate the Skill tool ([[permissions-and-modes]]): deny `Skill` to block all skills, or write `Skill(name)` for an exact match and `Skill(name *)` for a prefix. A few built-in commands, including `/init` and `/security-review`, are reachable through the Skill tool.

The `skillOverrides` setting hides skills without editing their files. In the `/skills` menu, `Space` cycles a skill's state, saving the choice to `.claude/settings.local.json`. Plugin skills are managed through `/plugin` instead.

| Value | Listed to Claude | In `/` menu |
| :-- | :-- | :-- |
| `"on"` | Name and description | Yes |
| `"name-only"` | Name only | Yes |
| `"user-invocable-only"` | Hidden | Yes |
| `"off"` | Hidden | Hidden |

## Arguments and substitutions

| Variable | Expands to |
| :-- | :-- |
| `$ARGUMENTS` | Full argument string. If no placeholder receives input, Claude Code appends `ARGUMENTS: <value>`. An indexed placeholder such as `$1` with no argument stays literal and doesn't count as receiving input; a named one expands to an empty string and does |
| `$ARGUMENTS[N]`, `$N` | Argument at 0-based index N, with shell-style quoting |
| `$name` | Named argument from `arguments` |
| `${CLAUDE_SESSION_ID}` | Current session ID |
| `${CLAUDE_EFFORT}` | Current effort level |
| `${CLAUDE_SKILL_DIR}` | Directory holding this `SKILL.md` |
| `${CLAUDE_PROJECT_DIR}` | Project root |
| `${CLAUDE_PLUGIN_ROOT}`, `${CLAUDE_PLUGIN_DATA}` | Plugin install and persistent data directories (plugin skills only) |

Escape a literal dollar before a digit as `\$1.00`. `${CLAUDE_SKILL_DIR}` and `${CLAUDE_PROJECT_DIR}` also expand in `allowed-tools`, e.g. `Bash("${CLAUDE_SKILL_DIR}/scripts/render.sh" *)`. A skill's argument names are filled in only for the first 64 names, each up to 64 characters. Stack skills at the start of a message (`/write-tests /fix-issue 123`) to load the first skill plus up to five more, each receiving the trailing text.

## Dynamic context injection

`` !`command` `` at the start of a line or after whitespace, or a fenced block opened with ```` ```! ````, runs before Claude sees the skill and is replaced by its output.

- A non-zero exit aborts the whole invocation. Exit 1 from search and comparison commands counts as a normal result; append `|| true` to other commands that may exit non-zero.
- Injected commands never prompt. A deny rule aborts the invocation; outside auto mode so does any non-allow result, so pre-approve the command in `allowed-tools`. In auto mode, the skill instead tells Claude to run the command itself.
- `PreToolUse` hooks don't fire for injected commands; use a `PreSkillShellCommand` hook to log or block the ones that pass the permission check.
- Each command runs under the Bash tool's 2-minute timeout.
- `"disableSkillShellExecution": true` in settings replaces commands from user, project, plugin, synced and additional-directory skills with a placeholder. Bundled and managed skills are unaffected.

## Run a skill in a subagent

`context: fork` starts a subagent of the `agent` type with the skill content as its prompt. It is not a fork of the conversation: the subagent sees no history, so the skill needs an explicit task, not only guidelines. It runs in the background by default; `background: false`, the VS Code extension's chat panel, `-p` runs, the Agent SDK, `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS=1` and a firing scheduled task all wait for it. A background fork gets the narrower background tool set, and `/rewind` does not undo its edits. In Desktop, cloud and Remote Control sessions (not on third-party providers) a running skill also offers **Run in background** (v2.1.337+); `background: false` keeps it in the conversation. The inverse pattern, a subagent that preloads skills, is on [[subagents]].

## Skills from MCP servers

MCP servers can provide skills (Claude Code v2.1.331 or later); Claude reads their supporting files as MCP resources ([[mcp]]). Because the server supplies the content, Claude Code ignores the frontmatter fields `allowed-tools`, `disallowed-tools`, `hooks`, `model`, `effort`, `context`, `agent`, `background`, `shell`, `paths` and `metadata`, doesn't run `!` commands, doesn't attach `@` references, and doesn't substitute `${CLAUDE_PROJECT_DIR}` or `${CLAUDE_SESSION_ID}`. Claude gets no `allowed-tools` grant, and an `allow` rule on the skill's name doesn't skip its prompt; set a rule for its server instead.

## Content lifecycle

Invoked content enters the conversation as one message and stays; the file is not re-read, so write standing instructions. Workspace trust does not gate `allowed-tools`, so review a repository's skills before running Claude Code there. After auto-compaction, Claude Code re-attaches the latest invocation of each skill, 5,000 tokens each within a 25,000-token budget filled most-recent first.

## Bundled skills

Bundled skills are prompt-based and invoked like your own. They include `/batch`, `/claude-api`, `/claude-approvals`, `/code-review`, `/dataviz`, `/debug`, `/design`, `/doctor`, `/eval-builder`, `/fewer-permission-prompts`, `/loop`, `/motion`, `/run`, `/run-skill-generator`, `/ship`, `/simplify`, `/steward`, `/update-config`, `/verify`, `/whiteboard` and `/workflow-authoring` (the last only when dynamic workflows are enabled). `/verify` runs only when you invoke it, and `/design` drafts a design canvas ([[artifacts]]). `/run-skill-generator` records a launch recipe at `.claude/skills/run-<name>/` for `/run` and `/verify` to follow. The full list is on [[slash-commands]].

Turn all bundled skills off with `disableBundledSkills`, or hide one with a `skillOverrides` entry of `"off"`. `/doctor` stays typable; hide it with `DISABLE_DOCTOR_COMMAND`.

## Skill listing budget

The listing always contains every skill name, but descriptions are shortened to fit 1% of the model's context window, dropping text from the least-invoked skills first. Each entry is capped at 1,536 characters (`skillListingMaxDescChars`). To make room, raise the budget with `skillListingBudgetFraction` (for example `0.02`) or a fixed `SLASH_COMMAND_TOOL_CHAR_BUDGET`, set low-priority skills to `"name-only"` in `skillOverrides`, and put the key use case first in each description.

`/doctor` estimates the listing's cost, the Skills row in `/context` shows its size after the budget, and `/skill-doctor` reports per-skill context cost and usage ([[context-window]]).

## Test and troubleshoot

- **Measure:** compare realistic prompts in fresh sessions with the skill on and off; `claude plugin eval` ([[plugins]]) automates this.
- **Not triggering:** put the words users say in `description`, ask Claude "What skills are available?", or invoke it with `/skill-name`. Malformed YAML loads the body with empty metadata; run with `--debug`, or `claude plugin validate .claude/skills`.
- **Hooks and skills:** `UserPromptSubmit` hooks run before a skill or custom slash command expands, so a hook that blocks the prompt also stops its embedded shell commands. A skill's own front-matter `UserPromptSubmit` hook first runs on the prompt after the one that invokes the skill. One source (a repo, your folder or a plugin) can register at most 1,024 skill hooks and 16,384 matcher characters per session.
- **Triggers too often:** narrow the description or set `disable-model-invocation: true`.
- **Personal skills gone:** look in `~/.claude/skills/.trash/` and move the folder back within 30 days.
