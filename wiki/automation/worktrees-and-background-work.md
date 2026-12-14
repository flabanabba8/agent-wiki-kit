---
title: Worktrees and Background Work
type: how-to
tldr: "Parallel sessions: worktrees, agent view, --bg"
sources:
  - raw/docs/official/worktrees.md
  - raw/docs/official/agent-view.md
  - raw/docs/official/agents.md
  - raw/docs/official/cli-reference.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.326-to-2.1.332.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[subagents]]", "[[agent-teams]]", "[[workflows]]", "[[sessions-and-checkpoints]]", "[[hooks]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [git-worktrees, agent-view, claude-agents, background-sessions, parallel-sessions]
valid_until: 2027-03-15
---

# Worktrees and Background Work

Claude Code has two tools for running several sessions on one machine at once. A **git worktree** gives a session its own checkout so its edits don't collide with other sessions. **Agent view** (`claude agents`) is one screen where you dispatch, watch and attach to **background sessions** that keep running with no terminal attached. Agent view is a research preview.

Pick the approach by who coordinates the work:

| Approach | Use when |
|---|---|
| [[subagents]] | A side task would flood your main conversation; Claude delegates it and collects a summary |
| Agent view | You have several independent tasks to hand off and check back on later |
| [[agent-teams]] | Claude should split a project, assign pieces and keep workers in sync (experimental, off by default) |
| [[workflows]] | A script should hold the plan: dozens to hundreds of agents, cross-checked results |
| [[claude-projects]] | Claude should start and track parallel cloud sessions from one ongoing conversation (public beta) |

Worktrees support all of these. `/batch` is a skill that splits one large change into 5 to 30 worktree-isolated subagents, each publishing its change (outside git, it needs a `WorktreeCreate` hook). Running many sessions multiplies token usage.

## Worktrees

### Start a session in a worktree

```bash
claude --worktree feature-auth     # or -w; omit the name for a generated one
claude --worktree "#1234"          # branch from a PR/MR number or URL -> .claude/worktrees/pr-1234
```

- The worktree goes in `.claude/worktrees/<name>/` on a new branch `worktree-<name>`. Add `.claude/worktrees/` to `.gitignore`.
- Interactive runs need workspace trust in that directory (run `claude` there once to accept). `claude -p --worktree` skips the trust check.
- If you pass a name whose directory already exists, Claude Code opens that worktree instead of creating one. If you removed a worktree with `git worktree remove` and reuse its name, Claude Code overwrites the `worktree-<name>` branch without checking for unmerged commits, so push or merge them first (`git fsck --no-reflogs` can find lost commits).
- Mid-session, ask Claude to "work in a worktree" and it uses the `EnterWorktree` tool (`ExitWorktree` to leave). `ExitWorktree` asks before removing a worktree that may hold unsaved work, and refuses in don't-ask mode or with nobody to answer unless an allow rule, auto mode or bypass permissions mode allows it. It also refuses while a background subagent or shell command may still be running in the worktree unless Claude passes `discard_changes`, and it never deletes a worktree another running session is using. Claude can also switch to another worktree under `.claude/worktrees/` by calling `EnterWorktree` with its path. If Claude wants to enter a path outside `.claude/worktrees/`, you are always asked, and only `bypassPermissions` mode skips that prompt.
- If `permissions.blockWritesOutsideWorkingDirectories` is on, Claude Code removes `EnterWorktree` and `ExitWorktree`. Start the session with `claude --worktree` instead; a background session needs `claude --bg --worktree`, `worktree.bgIsolation` set to `"none"`, or a `git worktree add` worktree under its start directory. Run `/status` to find which file sets the key.
- A worktree is a fresh checkout, so install dependencies there. To copy gitignored files such as `.env` into each new worktree, list them in `.worktreeinclude` at the project root (`.gitignore` syntax; only files that are both matched and gitignored get copied).

### Base branch

Set `worktree.baseRef` in settings:

| Value | Branches from |
|---|---|
| `"fresh"` (default) | The remote default branch (`origin/HEAD`). Claude Code fetches it (capped at five seconds, using the cached ref if the fetch fails) when it is more than 24 hours old, and falls back to local `HEAD` if there is no remote |
| `"head"` | Your current local `HEAD`, including unpushed commits. Use it when subagents must work on in-progress changes |

The fetch never waits for terminal input: a prompt for a password, passphrase or new SSH host counts as failure (for `--worktree "#1234"` that exits with `Error creating worktree: Failed to fetch PR/MR #<number>`; load the key in `ssh-agent` and run `git fetch` once by hand). You can't set it to a branch name. To start from a specific branch, run `git worktree add ../dir existing-branch` and start `claude` in that directory.

### Isolation enforcement

A session is isolated when you start it with `--worktree` (without `--tmux`) or Claude moves it with `EnterWorktree`. While it is isolated, Claude Code blocks these kinds of tool call, and the same checks apply to every subagent it spawns:
- `Edit`/`Write`/`NotebookEdit` calls that target the main checkout.
- Bash, PowerShell or Monitor commands whose working directory is (or can't be shown not to be) the main checkout.
- Bash or Monitor commands that, judging by the command text, point git at the main checkout (`git -C`, `--git-dir`, `GIT_DIR`, `GIT_WORK_TREE`, or `cd` then git).

A worktree shares these with the main checkout: the `.git` directory (so `git commit` works with the sandbox on), plugins installed at project scope, "don't ask again" Bash approvals (saved to the main checkout's `.claude/settings.local.json`), and, when the worktree has no `.claude/skills` at its root (for example because it is gitignored), the main checkout's project skills, agents and commands.

An isolated worktree session or agent is also refused `git bisect run`, `git maintenance register|start` and `scalar` set-up commands. With the sandbox on, `git worktree add`, `move` and `remove` fail read-only, as do commits in a worktree the session wasn't started in. Worktree creation refuses checkouts whose `.git` folders are links or hold hard links (use a plain clone).

These checks read the edit path, command directory and command text. A command can still reach the main checkout without git (a `cp` or shell redirect), or with git when the text doesn't show where git runs (inside a script, or a path worked out at run time). Your permissions and sandbox settings still apply to those commands.

In [[hooks]], `${CLAUDE_PROJECT_DIR}` stays at the directory the session started in. Read the `cwd` field of the hook input to get the worktree path.

### Subagents in worktrees

Ask Claude to "use worktrees for your agents", or add `isolation: worktree` to a custom subagent's frontmatter. A subagent in its own worktree takes its starting instruction files from the main conversation, and for worktrees in the default location it doesn't load the worktree root's `CLAUDE.md` or `.claude/rules/`. Claude Code deletes a subagent worktree that finishes with no changes. One with changes stays until the periodic sweep can remove it without losing work.

### Cleanup

- **When you exit an interactive session**: a clean, unnamed worktree is removed together with its branch. A named session, or a worktree that holds work (changed or untracked files, uncommitted submodule work, new commits), whose state can't be verified, or that is on another branch with commits past its starting commit, asks whether to keep or remove it (keeping lets you return with `claude --worktree <name> --resume <session-id>` from the main checkout; removing deletes the worktree and its own branch but never the other branch). Gitignored files such as `.env` don't count as work, so copy out any you need. If Claude Code finds another session in the worktree, it stays even if you choose removal. For a worktree your `WorktreeCreate` hook made, see `WorktreeRemove`.
- **`-p` runs** never clean up. Run `git worktree remove <path>`, and if git says it is locked, run `git worktree unlock` first.
- **The periodic sweep** removes subagent and background-session worktrees older than `cleanupPeriodDays`. It skips any worktree with changes or unpushed commits, and any worktree you made with `git worktree add` outside `.claude/worktrees/`. While an agent runs, Claude Code holds a `git worktree lock` on its worktree, and the sweep releases a lock left by a session whose process exited (never one you set yourself).
- A session that ended isolated in a worktree without exiting it returns to that worktree on resume (interactive, `--continue`/`--resume` with `-p`, and the Agent SDK). If the worktree directory is gone, the session continues in the launch directory. `--fork-session` starts in the launch directory. A worktree Claude made with git records the transcript under its directory; a hook-made one keeps it at the launch directory.

In the VS Code extension, reopening a conversation (or a window reload reopening it) resumes in the worktree if Claude Code created it under `.claude/worktrees/` and it still exists. The **Open** or **Open worktree** button on the chat panel's worktree banner opens it in a new window.

### Non-git VCS

For SVN, Perforce or Mercurial, configure `WorktreeCreate` and `WorktreeRemove` hooks. The create hook reads `name` from stdin JSON and prints the directory path it created. Claude Code does not process `.worktreeinclude` in that case. Have the hook create directories outside any git repository, or Claude Code refuses to use them.

### Common worktree errors

| Symptom | Fix |
|---|---|
| Git LFS files show up as pointer files | The repository's own filter drivers (for example from `git lfs install --local`) are skipped during creation. Run `git lfs pull` in the worktree |
| `Refusing to use <path> as an isolation worktree` | Follow the message's ending. The common case, `launch from the parent checkout`, means you should launch from the main checkout |
| Creation fails on a symlinked path | `.claude`, `.claude/worktrees` or the target is a symlink. Remove the symlink |
| `belongs to a different repository` or `is a leftover worktree` | The named directory under `.claude/worktrees/` isn't a worktree of this repository; remove or rename it |
| `Git was not run: the repository's own git config sets <key>` | A repo-level key such as `lfs.customtransfer.<name>.path` points Git LFS at a program. Move it to your global config, or remove it if you don't recognize it |

In stream-json output, `startup_failure_reason` is `worktree_unverified` or `worktree_resume_refused` for worktree startup errors, so scripts needn't match error text.

## Background sessions and agent view

### Get work into the background

| From | How |
|---|---|
| Shell | `claude --bg "investigate the flaky test"` (the prompt is positional; `--bg` can't be combined with `-p`). Add `--name`, `--agent code-reviewer`, `--model`, or `--resume <session-id>` |
| Shell, no model | `claude --bg --exec 'pytest -x'` runs a PTY-backed shell job |
| Inside a session | `/background` or `/bg` (optionally followed by a prompt), or `←` on an empty prompt. While a `/ship` or `/steward` watch is on, `/bg` leaves the session in the foreground, and a watch doesn't start in a background session (v2.1.331 or later) |
| Copy of a session | `/fork` copies the conversation into a new background session while the original keeps going. `/subtask` starts a forked subagent instead |
| Agent view | Type a prompt and press `Enter`. Each prompt starts a new session |

The footer shows `← for agents` for ten seconds after a session opens; afterwards it counts background sessions waiting on you (`← 2 agents`, `99+` above 99). `leftArrowOpensAgents` in `/config` turns the shortcut off for foreground sessions. In a fresh session with no messages `/bg` asks you to send a message first, while `←` works at once. If `claude --bg` runs in an untrusted directory it asks for trust first, and a prompt that merely contains `--bg` is delivered as text.

Pressing `←` moves the session to the background and stops a turn or `!` command started while it moves, instead of letting it finish out of sight. Background Bash and PowerShell commands stop at their `timeout` (default 30 minutes, at most 2 hours) in unattended sessions only: `-p`, the Agent SDK, CI and cloud. Terminal, desktop and VS Code sessions have no limit.

Each background session is its own Claude Code process, run by a **supervisor** service. Sessions keep running after you close agent view or your shell, and they survive sleep. Shutting the machine down stops them. When you background a session, in-flight shell commands, background subagents (together with everything they started) and `/loop` tasks move with it. A dynamic workflow doesn't continue by itself: ask Claude in the background session to relaunch it (see [[workflows]]), and subagents still running start over. The `Background this session?` dialog appears while foreground subagents, a pending permission prompt or question, or a queued message that can't move block the move.

### File isolation

Background sessions ask for folder trust, and Claude asks before using a worktree of a repository you haven't trusted, such as a submodule ([[permissions-and-modes]]).

Before it edits files, a background session moves into its own worktree under `.claude/worktrees/`. It skips that step if it is already in a linked worktree, if the directory isn't a git repository and no `WorktreeCreate` hook is configured, or if the write is outside the working directory. To opt a repository out, set:

```json
{ "worktree": { "bgIsolation": "none" } }
```

In its worktree, Claude commits without asking and pushes when a remote exists. It may open a draft PR, and it never pushes to `main`/`master`, force-pushes or merges. Git instructions in your task or CLAUDE.md take precedence.

### Using agent view

```bash
claude agents                                   # all projects
claude agents --cwd ~/projects/my-app           # one project
claude agents --permission-mode plan --model opus --effort high   # dispatch defaults
```

To open agent view in place of a new conversation, turn on **Open agents view by default** in `/config` (`defaultToAgentsView`). While agent view is open, finished agents usually stay ready for up to 4 hours. Rows are grouped under Ready for review (an open PR that needs review or has failing checks), Needs input, Working and Completed. States are Working, Needs input, Idle, Completed, Failed and Stopped. The icon shape shows whether the process is alive (`✻`), exited (`∙`), or a `/loop` sleeping between runs (`✢`).

| Key | Action |
|---|---|
| `Space` | Peek at the latest output or pending question, and reply inline |
| `Enter` / `→` | Attach to the full session (`←` on an empty prompt detaches) |
| `Ctrl+X` twice | Stop, then delete |
| `Ctrl+T` / `Ctrl+R` / `Ctrl+S` | Pin / rename / group by directory |
| `?` | Show all shortcuts |
| `Esc` | Close peek, clear input (two presses to clear a prompt on v2.1.323 or later), or exit |

In the dispatch input, `@<repo>` targets a child repository, a first word or `@name` that matches a subagent runs that subagent, `! <cmd>` starts a shell job, and a bare `/resume` brings back a past session. Filters include `s:blocked`, `s:<state>` or a group such as `s:ready`, `a:<name>`, `n:<text>` (v2.1.287 or later) and `#<PR>`. `/model`, `/effort` and `/fast` (the last two need v2.1.299 or later) typed in the dispatch input set what sessions you dispatch next start with, for this agent view window only; `claude agents --effort ultracode` starts sessions in ultracode. `claude agents` also takes `--agent`, `--dangerously-skip-permissions`, `--allow-dangerously-skip-permissions` and `--restricted` (v2.1.248 or later). Detaching never stops a session. Run `/stop` inside it to end it.

A session dispatched from `claude agents` opened in a shell, or from `claude --bg`, starts the way a new `claude` in that directory would. `/bg` and `←` keep the session's current permission mode. `claude --bg` in a directory that hasn't passed the workspace trust prompt asks for trust first, or exits when not run interactively. A `--setting-sources` restriction carries over to sessions spawned by `/bg`, `claude agents`, teammates and `--worktree --tmux`.

### Manage from the shell

| Command | Purpose |
|---|---|
| `claude agents --json [--all]` | Session list as JSON: `state` is `working`, `blocked`, `done`, `failed` or `stopped`. This is the supported interface; files under `~/.claude/jobs/` are not |
| `claude attach <id>` / `claude logs <id>` | Attach to a session / print its recent output |
| `claude stop <id>` / `claude respawn <id>` (`--all`) | Stop / restart onto the current binary |
| `claude rm <id>` | Remove a session. The worktree is kept if it has uncommitted changes or unpushed commits |
| `claude daemon status` / `claude daemon stop --any --keep-workers` | Inspect / restart a stalled supervisor without killing sessions |

Each session gets `CLAUDE_JOB_DIR`, and writes to `$CLAUDE_JOB_DIR/tmp` don't prompt. `claude --bg --safe-mode` starts a session with customizations off. The supervisor stops a session's process after about an hour idle and unattached, and attaching starts it again from where it left off.

To turn agent view off, set `disableAgentView: true` or `CLAUDE_CODE_DISABLE_AGENT_VIEW`.

### Gotchas

- Deleting a session in agent view removes its Claude-created worktree, uncommitted changes included; `claude rm` keeps a worktree with uncommitted changes and refuses to delete one with unpushed commits unless you push them or use the `--discard-unpushed` command the refusal prints. A worktree you made yourself, or one whose `.git` file is gone, stays on disk. If you see `worktree kept because session <id> also uses it`, another session shares the worktree: the deleted session leaves the list, but the worktree and its uncommitted changes stay until you delete the other session too (commit and push first). Commit first.
- Each session draws on your subscription usage separately, so ten sessions use quota roughly ten times as fast.
- After a reboot, sessions show as failed (within 48 hours) or stopped. Attach or reply to resume them.
- On macOS, background sessions restart the next time you open `claude agents` after you log out of your Mac.
- A background session shows `Not logged in` while interactive sessions work: confirm `/login` or an API key, run `claude daemon stop --any --keep-workers`, run `claude agents` to start a fresh supervisor (from a shell where `CLAUDE_CODE_OAUTH_TOKEN` is set, if you use it), then `claude respawn <id>` and resend your message.

For resuming and naming sessions in general, see [[sessions-and-checkpoints]]. To run agents from a script instead, see [[headless-mode]].
