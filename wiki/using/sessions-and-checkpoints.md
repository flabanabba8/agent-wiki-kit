---
title: Sessions and Checkpoints
type: how-to
tldr: "Resume, branch, rewind to undo edits, transcripts"
sources:
  - raw/docs/changelog-2.1.339-to-2.1.341.md
  - raw/docs/official/sessions.md
  - raw/docs/official/checkpointing.md
  - raw/docs/official/env-vars.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
related: ["[[context-window]]", "[[worktrees-and-background-work]]", "[[headless-mode]]", "[[permissions-and-modes]]", "[[cli-reference]]"]
created: 2026-09-15
updated: 2026-12-10
confidence: high
last_verified: 2026-12-10
aliases: [resume-session, continue-conversation, rewind, checkpoints, fork-session]
---

# Sessions and Checkpoints

A **session** is a saved conversation tied to a project directory. The CLI writes it continuously to a local transcript, so you can close the terminal, run `/clear`, or crash, and then pick up where you left off. **Checkpoints** are automatic snapshots of Claude's file edits, one per prompt, that let you rewind code, conversation, or both. The desktop app, claude.ai/code, and the VS Code extension keep their own session history; this page covers the CLI.

## Resume a session

| Command | What it does |
|:--|:--|
| `claude --continue` | Reopen the most recent conversation in the current directory |
| `claude --resume` | Open the session picker |
| `claude --resume <name>` | Resume a named session (opens the picker if the name is ambiguous) |
| `claude --resume <session-id>` | Resume by ID, from any directory on this machine |
| `claude --resume <transcript-path>` | Resume from an absolute `.jsonl` path |
| `claude --from-pr <number>` | Picker filtered to sessions linked to that pull request |
| `/resume [name]` | Switch conversations from inside a session |

Sessions created with `claude -p` or the Agent SDK are hidden from the picker and from `claude --continue`; resume them by ID. Sessions whose first prompt was `/loop` are hidden too. `claude --continue` won't attach to a background session that is still running; use `claude agents` for that (see [[worktrees-and-background-work]]).

An interactive session you start inside another one, such as in a terminal window Claude opened, doesn't appear in the picker of terminals you opened yourself, and `claude --continue` skips it there too. Resume it with `claude --resume <session-id>`, taking the ID from its transcript file name (a session that wasn't saved can't be resumed). To make your next such session appear in the picker, start it with `CLAUDE_CODE_FORCE_SESSION_PERSISTENCE=1`.

**What comes back on resume:**

- Full history, including tool calls. A compacted session continues from the last compaction's summary, the messages it left unsummarized, and every message since. When `CLAUDE_CODE_RESUME_INTERRUPTED_TURN` continues an interrupted turn, the interrupted tool calls are dropped unless `CLAUDE_CODE_RESUME_SHOWS_CUT_OFF_CALLS=1` keeps them marked as cut off.
- With `--resume` or `--continue`, the model the session was using, unless `--model`, `ANTHROPIC_MODEL`, or a pinned-family variable picks one, or the model is retired or excluded by `availableModels`.
- An active goal and scheduled tasks (with exceptions).
- The permission mode, when you resume from a terminal with `--continue`, `--resume <session-id>`, or `--resume <name>` matching one session. Pass `--permission-mode` or `--dangerously-skip-permissions` to override. Exceptions: a `bypassPermissions` session starts in the normal starting mode, `auto` returns only if you still meet the requirements, and a Manual session starts in Manual when a new session would start in auto. The picker and `/resume` don't restore the stored mode, except that a conversation that ended in plan mode resumes in plan mode (not with `--fork-session`, and not when a deny rule removes `ExitPlanMode` or `permissions.denyInsteadOfPrompting` is on). `claude -p --resume` starts in the mode a new `-p` run would, except for plan mode under a permission prompt tool. See [[permissions-and-modes]].

**What doesn't come back:** background Bash and monitor tasks. Also the launch flags `--mcp-config`, `--settings`, `--plugin-dir`, `--fallback-model`, `--add-dir`, and the tool-access flags `--tools`, `--allowedTools`, `--disallowedTools` (pass them again) and directories added with `/add-dir`. Settings files are re-read, so configuration stored there needs nothing extra.

**Resuming a running background session.** If the conversation belongs to a background session that is still running, `claude --resume` and `/resume` open the running session itself (v2.1.285 or later). From the shell it runs `claude attach`, and a prompt on the command line is sent as the session's next turn. Piped input or output, session-configuring flags such as `--permission-mode`, `--model` or `--settings`, output flags such as `--output-format`, and limit flags such as `--max-turns` stop it: nothing is sent and the command exits 1 naming `claude attach <id>`. Add `--fork-session` to resume a copy. Don't repeat launch flags for a running or `--bg`-resumed background session; it keeps its own.

**Another account.** Before a conversation continues on a different account or organization than it started on, the terminal asks whether to exit, change login or continue in a copy; the "This session belongs to another account" dialog has a "don't ask again" choice, and `CLAUDE_CODE_DISABLE_ACCOUNT_DIALOG=1` turns the dialog off. `claude -p` stops instead of asking ([[headless-mode]]).

**"Resume this conversation?" dialog.** On Pro, Max and Ultra plans, resuming a long conversation after a long break or on a different model can show an estimate of the share of your 5-hour usage limit that the saved conversation alone would use. The cost lands when you send your first message after **Resume**. **Start a new conversation** switches to unrelated work, and `/resume` reopens the old one later.

**Resume from summary.** On Pro and Max, resuming a session idle for more than about an hour and larger than 100,000 tokens opens a dialog, because the prompt cache has expired and the next request reprocesses everything once.

- **Resume from summary** runs `/compact` so later requests carry a summary.
- **Resume full session as-is** keeps every detail at full per-request cost.
- **Don't ask me again** stops the dialog from appearing.

## The session picker

Each row is labeled with the first of these that exists: the name you set, the AI-generated title, a conversation summary, or one of your prompts. Sessions from `/branch` or `--fork-session` appear as separate rows.

| Key | Action |
|:--|:--|
| `Enter` / `Space` | Resume / preview |
| `Ctrl+R` | Rename the highlighted session |
| `/` or typing | Search; paste a GitHub, GitLab, or Bitbucket PR/MR URL to find the session that created it |
| `Ctrl+W` | Widen to all worktrees of this repository |
| `Ctrl+A` | Widen to every project on this machine |
| `Ctrl+B` | Filter to the current git branch; press again to show all |

A session from another worktree resumes in place. For an unrelated project, the picker copies a `cd` plus resume command to your clipboard instead.

## Name your sessions

Named sessions are easy to find and resume. Name one at startup with `claude -n auth-refactor`, during a session with `/rename auth-refactor` (the name shows on the prompt bar), or from the picker with `Ctrl+R`. Accepting a plan in plan mode titles an unnamed session from the plan. Unnamed sessions get a generated title from the first prompt (not for a `claude -p` run started from a shell or script), and that title also works with `--resume`. The default display name, such as `my-app-3f`, is not a resume handle. If you pick a name another live session already uses, Claude Code appends a two-word suffix to yours.

## Branch a session

`/branch [name]` copies the conversation so far into a new session and switches you into it, leaving the original untouched. From the shell, add `--fork-session`:

```bash
claude --continue --fork-session
```

- **Permissions:** an in-process `/branch` keeps your "allow for this session" grants. A `--fork-session` process starts without them.
- **Background work:** running background subagents and Bash commands keep running, and their output lands in the branch.
- **Remote Control:** connected clients follow you into the branch.
- **Concurrent use:** resuming one session in two terminals without forking interleaves both into a single transcript.

## Undo file edits: checkpoints and `/rewind`

Every prompt that starts a turn creates a checkpoint of the files Claude's editing tools touched. Snapshots are kept for the 100 most recent checkpoints, survive resume, and are swept with other session data after about 30 days (`cleanupPeriodDays`).

Open the rewind menu with `/rewind` (aliases `/checkpoint`, `/undo`) or `Esc` `Esc` on an empty prompt (in vim mode, from NORMAL mode; outside vim mode, double `Esc` with text in the prompt clears it to input history instead). Pick a prompt, then an action. The two code restore options appear only when the selected checkpoint has tracked file changes:

| Action | Effect |
|:--|:--|
| Restore code and conversation | Revert both to that point |
| Restore conversation | Rewind messages, keep current files |
| Restore code | Revert files, keep the conversation |
| Summarize from here | Compress this point onward into a summary |
| Summarize up to here | Compress everything before this point, keep later messages |
| Never mind | Exit without changes |

Summarizing doesn't touch files, and `DISABLE_COMPACT=1` disables the Summarize options. To steer a summary, highlight a Summarize option and type instructions in its **add context (optional)** field. After restoring the conversation, the original prompt comes back into the input so you can edit and resend it. If you ran `/clear` earlier in the same process, the top entry `/resume <session-id> (previous session)` returns to the cleared conversation.

**Checkpoints don't capture:**

- Files that only Bash commands (`rm`, `mv`, `cp`, a script) changed. Once Claude has edited a file with its editing tools, rewind also undoes later Bash changes to that file
- Subagent edits to files Claude hadn't already edited itself, except a foreground forked skill; revert those with git
- A message you typed mid-turn is marked **No code restore**; select the prompt that started the turn instead
- Changes you or other sessions make outside Claude's edits. Files Claude's editing tools never touched stay as they are, but restoring code can discard later changes to a file Claude did edit, so commit or copy it first
- Symlinked or hard-linked files, which are skipped with a `Restored the code, but skipped N files` warning

Checkpoints are session-level undo, not version control. Keep committing with git.

## Managing context inside a session

- `/clear` starts an empty context and saves the old conversation for `/resume`.
- `/compact [instructions]` replaces history with a focused summary.
- `/context` shows what is using space.

When to use which is covered in [[context-window]].

## Export and storage

- **Human-readable copy:** `/export [filename]` copies or saves the conversation as plain text. On v2.1.327 or later, a filename you pass can't already exist.
- **For scripts:** use `claude -p --output-format json`, or send a follow-up to an existing session:

  ```bash
  claude -p --resume <session-id> --output-format json "summarize what we changed" | jq -r '.result'
  ```

  Hooks and status line commands also receive a `transcript_path` field. See [[headless-mode]].
- **Location:** transcripts are JSONL at `~/.claude/projects/<project>/<session-id>.jsonl`, where `<project>` is the working directory path with non-alphanumerics replaced by `-`. The line format is internal and changes between releases, so don't parse it directly.

| To | Set |
|:--|:--|
| Move storage off `~/.claude` | `CLAUDE_CONFIG_DIR` |
| Choose the `<project>` directory name (requires `CLAUDE_CONFIG_DIR`) | `CLAUDE_CODE_PROJECT_DIR_NAME` |
| Change the 30-day retention | `cleanupPeriodDays` in settings |
| Stop writing transcripts | `CLAUDE_CODE_SKIP_PROMPT_HISTORY` |
| Cap transcript growth in a long `-p` or SDK session | `CLAUDE_CODE_TRANSCRIPT_LOCAL_GC=1` |
| Name your own wrapper in the exit resume hint | `CLAUDE_CODE_RESUME_HINT_COMMAND` |
| Skip persistence for one `-p` run | `--no-session-persistence` |

To delete a project's transcripts and related state early, run `claude purge`. All session flags are listed in [[cli-reference]].
