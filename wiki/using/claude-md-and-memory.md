---
title: CLAUDE.md and Memory
type: reference
tldr: "CLAUDE.md, AGENTS.md, rules, auto memory"
sources:
  - raw/docs/official/memory.md
  - raw/docs/official/best-practices.md
  - raw/docs/official/context-window.md
  - raw/docs/official/prompt-caching.md
  - raw/docs/official/commands.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
related: ["[[context-window]]", "[[skills]]", "[[hooks]]", "[[settings]]", "[[enterprise-admin]]", "[[prompting-and-workflows]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [claude-md, auto-memory, claude-rules, memory-md, project-instructions]
---

# CLAUDE.md and Memory

Two mechanisms carry knowledge between sessions: CLAUDE.md files and auto memory.

| | CLAUDE.md files | Auto memory |
|---|---|---|
| Written by | You | Claude |
| Scope | Project, user, or org | Per repository, shared across worktrees |
| Loaded | Every session, full content | Sessions with auto memory on, first 200 lines or 25KB of `MEMORY.md` |
| Use for | Coding standards, workflows, architecture | Your preferences, corrections, context Claude can't derive from code |

Both are **context, not enforcement**: Claude reads them and tries to follow them. For anything that must happen regardless of what Claude decides, use a hook ([[hooks]]) or permission rules ([[permissions-and-modes]]).

## CLAUDE.md

Add an entry when Claude makes the same mistake twice, when review catches something Claude should have known, or when a new teammate would need the same context. Keep CLAUDE.md to facts needed in every session: build commands, conventions, layout, "always do X" rules. Multi-step procedures belong in [[skills]]; area-specific guidance in a path-scoped rule.

### Locations

Listed in load order, broadest first:

| Scope | Location | Shared with |
|---|---|---|
| Managed policy | `CLAUDE.md` in the managed-settings directory for your platform ([[enterprise-admin]]) | Everyone on the machine; can't be excluded |
| User | `~/.claude/CLAUDE.md` | Just you, all projects |
| Project | `./CLAUDE.md` or `./.claude/CLAUDE.md` | Team, via source control |
| Local | `./CLAUDE.local.md` (gitignore it) | Just you, this project |

**How they load:**

- Files in the working directory **and the directories above it** load at launch, concatenated rather than overridden: highest directory first, working directory last, `CLAUDE.local.md` after `CLAUDE.md` at each level. Claude Code skips the filesystem root, so for a session started in `/app`, use `/app/CLAUDE.md`, not `/CLAUDE.md`. **Subdirectory** files load on demand when Claude reads files there.
- Block-level HTML comments (`<!-- notes -->`) are stripped before injection, so they cost no tokens.
- Files from `--add-dir` directories load only with `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD=1`.
- A CLAUDE.md up to 4 MiB loads in full; larger files are skipped. The content arrives as a user message after the system prompt.

### Generate one with `/init`

`/init` analyzes the codebase and writes build commands, test instructions, and conventions. If CLAUDE.md already exists, it suggests improvements instead. It also pulls in relevant Cursor rules (`.cursor/rules/`, `.cursorrules`) and Copilot rules (`.github/copilot-instructions.md`). Set `CLAUDE_CODE_NEW_INIT=1` (safe to leave set) for an interactive flow that asks which artifacts to set up (CLAUDE.md, skills, hooks) and shows a proposal before writing; it also reads `AGENTS.md`, `.devin/rules/`, `.windsurf/rules/`, and `.clinerules`. `/import` copies another coding agent's instruction files, MCP servers, commands, subagents, and skills into Claude Code.

### Write instructions that stick

- **Size:** under 200 lines per file. Longer files cost context and reduce adherence. In the terminal, a warning appears at startup and in `/status` when a file that loads at session start is too large (40,000 characters per file with a 200K context window), or when files under that size add up past a combined limit.
- **Structure:** use headers and bullets, not dense paragraphs.
- **Specificity:** make instructions verifiable. Write "Use 2-space indentation", not "Format code properly". Write "Run `npm test` before committing", not "Test your changes".
- **Consistency:** when two rules contradict, Claude may pick either. Review nested files and rules periodically.
- **Emphasis:** add "IMPORTANT" only to the one line Claude keeps skipping.
- **The pruning test:** for each line, ask "Would removing this cause Claude to make mistakes?" If Claude asks about something CLAUDE.md already answers, the phrasing is ambiguous.

| Include | Exclude |
|---|---|
| Bash commands Claude can't guess | Anything Claude can learn by reading the code |
| Style rules that differ from defaults | Standard language conventions |
| Test instructions and preferred runners | Detailed API docs (link instead) |
| Repo etiquette (branch naming, PR conventions) | Frequently changing information |
| Project-specific architectural decisions | Long tutorials or file-by-file descriptions |
| Env quirks, required env vars, gotchas | "Write clean code" |

`/doctor prompt-audit` (v2.1.283 or later, through the bundled claude-api skill) reports outdated, broken-reference or contradictory instructions across CLAUDE.md, CLAUDE.local.md, AGENTS.md, rules, skills, commands, subagents and output styles under `.claude/` and `~/.claude/`, with proposed edits; pass a path to audit one file. Nothing changes until you ask. `/doctor` proposes trims for a checked-in CLAUDE.md. It cuts derivable content such as layouts, dependency lists, and architecture overviews, and keeps pitfalls, rationale, and non-default conventions.

### Imports

```text
See @README.md for project overview and @package.json for npm commands.
- git workflow @docs/git-instructions.md
- @~/.claude/my-project-instructions.md
```

- A path with spaces needs a backslash before each space (`@Design\ Docs/api.md`); a quoted path isn't imported.
- Relative paths resolve from the importing file. Imports nest up to **four hops**, and imports inside code spans and fenced blocks are ignored, so `` `@README.md` `` stays literal.
- Imported files load at launch, so imports organize content without saving context.
- The first time you start an interactive terminal session in a project whose files import a path outside the working directory, Claude Code asks for approval; decline and those imports stay disabled. Imports in your own user-scope files load without asking.
- A gitignored `CLAUDE.local.md` exists only in the worktree where you made it; to share personal notes across worktrees, import a file from your home directory.

### AGENTS.md

Claude Code can read `AGENTS.md` as your project instructions, so a repository already set up for other coding agents needs no `CLAUDE.md`, import, or setting. By default it reads your `AGENTS.md` files only when no `CLAUDE.md`, `.claude/CLAUDE.md`, or `CLAUDE.local.md` sits in the working directory or above it, and your CLAUDE.md files instead when one does. Your `~/.claude/CLAUDE.md`, the managed policy file, and `.claude/rules/` don't count for that check and load either way — but a `CLAUDE.local.md` holding your uncommitted notes does count, and stops Claude reading `AGENTS.md` until you change the setting below.

When `AGENTS.md` loads, every `AGENTS.md` and `.claude/AGENTS.md` in the working directory and its parents loads at session start. A subdirectory's `AGENTS.md` loads when Claude reads a file there and that subdirectory has none of the three CLAUDE.md files. `@path` imports expand and `claudeMdExcludes` applies as for CLAUDE.md, and subagents that skip project instructions skip these too. `AGENTS.local.md`, `AGENTS.override.md`, and anything under `.agents/` are never read.

**Choose which files load** in `/config` → **Project instructions**:

| Value | Claude reads |
|---|---|
| `claude-md-or-agents-md` | The default above |
| `claude-md-and-agents-md` | Both, each directory's CLAUDE.md first and its AGENTS.md after; one already loaded through an import or symlink isn't read twice |
| `claude-md` | CLAUDE.md files only |
| `managed-only` | Only the managed CLAUDE.md and auto memory at launch; a subdirectory's CLAUDE.md and rules still load when Claude reads a file there |

In a settings file, set it under the built-in `cc-plugin-agents-md@builtin` plugin in `pluginConfigs` — in `~/.claude/settings.json`, a `--settings` file, or managed settings, since project and local files are ignored. It applies from your next message.

```json
{ "pluginConfigs": { "cc-plugin-agents-md@builtin": { "options": { "instructionFiles": "claude-md-and-agents-md" } } } }
```

To check that Claude read your `AGENTS.md`, run `/memory` and look for its path in the list. A directly-read `AGENTS.md` differs from a CLAUDE.md in two ways: `CLAUDE_CODE_ADDITIONAL_DIRECTORIES_CLAUDE_MD` doesn't load an added directory's `AGENTS.md`; and an external `@path` import loads with no prompt if you already approved external imports, and otherwise not at all.

Some sessions read CLAUDE.md only, with no **Project instructions** row in `/config`: ones that don't fetch feature flags, such as Amazon Bedrock and other third-party providers or telemetry off; the first session after an install or upgrade; ones with `disableAllHooks` or `allowManagedHooksOnly` set; and ones where you disabled the `agents-md` plugin in `/plugin`.

**To share one file with other coding tools** in those sessions, alongside a `CLAUDE.md`, or under `claude-md`, put `@AGENTS.md` at the top of a `CLAUDE.md` beside it with any Claude-specific instructions below the import. A symlink (`ln -s AGENTS.md CLAUDE.md`, silent on success) works when you need nothing extra, with two constraints: Edit and Write refuse to write through a symlink and direct Claude to edit `AGENTS.md` instead, and on Windows a symlink needs Administrator or Developer Mode while Git checks a committed one out as a plain one-line file unless `core.symlinks` is on.

## Rules: `.claude/rules/`

Put one topic per markdown file in `.claude/rules/`; subdirectories are found recursively. **Unscoped rules** (no `paths`) load at launch with the same priority as `.claude/CLAUDE.md`. **Path-scoped rules** load only when Claude reads a matching file:

```markdown
---
paths:
  - "src/**/*.{ts,tsx}"
  - "tests/**/*.test.ts"
---
- All API endpoints must include input validation
```

| Pattern | Matches |
|---|---|
| `**/*.ts` | TypeScript files anywhere |
| `src/**/*` | Everything under `src/` |
| `*.md` | Markdown in the project root |
| `src/components/*.tsx` | Components in one directory |

- Brace expansion multiplies patterns. A rule's `paths` list shares a budget of 1,000 expanded patterns and 4 MiB, and a pattern that would exceed it matches nothing.
- Escape a literal `[` inside single quotes, as in `'photos \[2024/**'`. An unreadable `[` makes that pattern invalid: it matches nothing, and the rule's other patterns keep working.
- **Frontmatter:** `paths` (a YAML list or comma-separated string) is the only field read; others are ignored. Unparseable YAML loads the rule unscoped (`claude --debug` shows why).
- **User rules** in `~/.claude/rules/` apply to every project and load before project rules. Neither overrides the other, so if they conflict Claude may follow either.
- Path-scoped rules also load when Claude views a matching file with a read-like Bash command such as `cat` or `head` on one file, and when it reaches the file through a symlinked project path. Patterns are relative to the rule's base directory: the directory holding the `.claude` folder for project rules, the session's primary working directory for user rules. For a sibling git worktree, start Claude Code in that worktree or `/cd` there.
- **Symlinks** into `.claude/rules/` work. A target outside the working directory is treated like an external import: approval is asked once per project, and then only linked rules without `paths` load. Symlinks to network paths (UNC shares, `/net`) don't load; `\\wsl$` paths are fine. Shared rules in `~/.claude/rules/` need no approval.
- Path-scoped rules and nested CLAUDE.md files live in message history, so compaction summarizes them away until a matching file is read again. If a rule must survive compaction, remove its `paths:` or move it to the root CLAUDE.md.

## Teams and monorepos

- **Org-wide:** deploy the managed-policy file with MDM, Group Policy, or Ansible, or put the content in the `claudeMd` key of `managed-settings.json`. Managed CLAUDE.md gives behavioral guidance; enforcement belongs in managed settings ([[enterprise-admin]]).
- **Skip irrelevant files** with `claudeMdExcludes`, globs matched against absolute paths. Arrays merge across settings layers. Managed-policy CLAUDE.md can't be excluded.

```json
{ "claudeMdExcludes": ["**/monorepo/CLAUDE.md", "/home/user/monorepo/other-team/.claude/rules/**"] }
```

## Auto memory

Claude saves notes for itself as it works, and not every session. Each note's frontmatter records its `type`:

- `user`: your role, expertise, and preferences
- `feedback`: corrections you give and approaches you confirm
- `project`: ongoing work, deadlines, and decisions not visible in code or git
- `reference`: where to find outside information such as trackers and dashboards

It skips anything derivable from the code or already in CLAUDE.md. "Remember that the API tests require a local Redis" goes to auto memory; say "add this to CLAUDE.md" to put it there.

**Storage.** Memory lives in `~/.claude/projects/<project>/memory/`, one directory per git repo, shared by all worktrees and subdirectories, and local to the machine:

```text
~/.claude/projects/<project>/memory/
├── MEMORY.md            # index, one line per memory, loaded at session start
├── user_role.md
└── feedback_testing.md  # topic files, read on demand
```

- While auto memory is on, only the first **200 lines or 25KB** of `MEMORY.md` load at startup. Claude Code reminds Claude to tighten the index as it nears the limit and errors when it goes over.
- Memory files are exempt from the `cleanupPeriodDays` sweep, and Claude Code stamps a `modified` ISO 8601 timestamp into files it writes.
- A subagent can keep its own auto memory via its `memory` field ([[subagents]]).

**Controls.** Auto memory is on by default in local sessions; sessions in a self-hosted environment (outside Claude Tag sessions) start with it off. In a background session or a session another Claude session started, the toggle can turn it off but not back on; use a session you start directly in your terminal. `/memory` toggles auto memory (writing `autoMemoryEnabled` to `~/.claude/settings.json`) and opens the folder, which is plain markdown. `"autoMemoryEnabled": false` in a project's settings turns it off there, `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` turns it off by environment, and `"autoMemoryDirectory"` moves the folder (absolute or `~/`).

| Want | Do |
|---|---|
| Toggle it | `/memory` → auto memory toggle (writes `autoMemoryEnabled` to `~/.claude/settings.json`) |
| Off for one project | `"autoMemoryEnabled": false` in the project's settings |
| Off via env | `CLAUDE_CODE_DISABLE_AUTO_MEMORY=1` |
| Different location | `"autoMemoryDirectory": "~/my-custom-memory-dir"` (absolute or `~/`). From project settings it needs workspace trust, and is ignored while `blockReadsOutsideWorkingDirectories` is on |
| Browse or edit | `/memory` → open the auto memory folder. It's plain markdown |

## When edits apply

`/memory` lists every CLAUDE.md, CLAUDE.local.md, and memory location in user and project scope, and opens one in your editor, creating it if needed. `/context all` shows which CLAUDE.md and rules files actually loaded, under **Memory files**.

Project-root and user CLAUDE.md are read once at session start, so **editing them mid-session has no effect** until `/clear`, `/compact`, or a restart. Nested CLAUDE.md files and path-scoped rules that haven't loaded yet do pick up edits.

## Troubleshooting

| Symptom | Check |
|---|---|
| Claude ignores CLAUDE.md | `/context all` → **Memory files**. Confirm the location loads for this session, be more specific, resolve conflicts |
| `AGENTS.md` seems unread | A `CLAUDE.md`, `.claude/CLAUDE.md`, or `CLAUDE.local.md` in the working directory or above, other than `~/.claude/CLAUDE.md`; or `/config` → **Project instructions** missing, `claude-md`, or `managed-only` |
| Want system-prompt-level instructions | `--append-system-prompt` at launch (best for scripts; see [[cli-reference]]) |
| Unsure which files loaded and why | Log them with the `InstructionsLoaded` hook |
| Instruction gone after `/compact` | It was said only in chat, sits in a nested CLAUDE.md, or is a path-scoped rule that hasn't matched again. Move it to root CLAUDE.md |
| CLAUDE.md too large (the startup notice counts all instruction files and `@` imports together) | Move content to path-scoped rules or skills, or run `/doctor` for trim proposals |
