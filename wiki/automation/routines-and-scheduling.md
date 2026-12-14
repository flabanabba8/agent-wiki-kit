---
title: Routines and Scheduling
type: how-to
tldr: "Routines, /schedule, /loop, cron tools"
sources:
  - raw/docs/official/routines.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.326-to-2.1.332.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/official/scheduled-tasks.md
  - raw/docs/official/desktop-scheduled-tasks.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[claude-code-on-the-web]]", "[[desktop-app]]", "[[ci-cd-and-code-review]]", "[[mcp]]", "[[channels]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [cloud-scheduled-tasks, scheduled-tasks-was-routines, routines, schedule-command, loop-command, cron-tasks, scheduled-tasks]
valid_until: 2027-03-15
---

# Routines and Scheduling

Claude Code can run prompts on a schedule in three places. Pick one by where the work must run:

| | Cloud scheduled task (routine) | Desktop scheduled task | `/loop` (in-session) |
|---|---|---|---|
| Runs on | Anthropic cloud (or a self-hosted environment) | Your machine | Your machine |
| Machine must be on | No | Yes | Yes |
| Open session needed | No | No | Yes |
| Survives restarts | Yes | Yes | Restored on `--resume`, with exceptions |
| Local files | No (fresh clone) | Yes | Yes |
| MCP | Connectors per task | Config files and connectors | Inherits from the session |
| Permission prompts | Auto mode by default | Set per task | Inherits from the session |
| Minimum interval | 1 hour | 1 minute when Claude sets it, 1 hour in the forms | 1 minute |

To react to events as they happen instead of polling, use [[channels]]. For scheduled CI jobs, see [[ci-cd-and-code-review]].

## Cloud scheduled tasks (routines)

A **cloud scheduled task** saves a prompt, one or more GitHub repositories, a cloud environment and a set of connectors, and runs them automatically as a full Claude Code cloud session. They are a research preview on Pro, Max, Ultra, Team and Enterprise. On Enterprise plans with Chat and Cowork unified turned on, cloud scheduled tasks in claude.ai chat and Claude Cowork are generally available while the Claude Code ones stay in preview. The feature's earlier name, routines, still appears in the web address `claude.ai/code/routines`, the `/routines` alias, the `/fire` endpoint path, its beta header, the `<routine-fire-payload>` tag, and, in some Desktop app versions with a third-party provider, the **Routines** sidebar entry and **New routine** button. Tasks belong to your individual account and are not shared. Commits, PRs and connector actions appear under your identity. Ask Claude for scheduled work inside a project and the routine it creates runs as threads there, listed on the project's **Routines** tab ([[claude-projects]]).

### Create

- **Web:** [claude.ai/code/routines](https://claude.ai/code/routines) → **New task** or **New**. If a menu with **Set up manually** opens, select it.
- **CLI:** `/schedule` (alias `/routines`), for example `/schedule daily PR review at 9am` or `/schedule in 2 weeks, open a cleanup PR that removes the feature flag`. Claude asks follow-up questions and then saves the task. A task with only API or GitHub triggers has no next run time.
- **Desktop:** Code tab → **Scheduled** → **New task** or **New**, or the full-page form's **Cloud** option. Choosing **Local** (or turning on **Only on this computer**) creates a Desktop scheduled task instead.

All three surfaces write to the same account. The form sets:
- **Prompt, model and effort.** Write the prompt to be self-contained with explicit success criteria. There is no permission-mode picker: a run starts in auto mode unless auto mode is unavailable, and then it keeps the mode it launched in. A trigger delivers the saved prompt as the session's assignment, so it can't act as approval or consent for actions during the run. If nobody answers when Claude asks to open a web page, it searches for the page instead. For when a run publishes an artifact without asking, see [[artifacts]]; give a page-refreshing task an artifact you already published.
- **Repositories.** Each is cloned from its default branch on every run. Claude pushes to `claude/`-prefixed branches. A push to any other branch is rejected if the branch is protected, has someone else's open PR, or carries commits by other authors.
- **Environment.** Controls network access, environment variables and a cached setup script. The **Default** environment uses **Limited** network access with **Allow package managers** checked, reaching a default allowlist. Other hosts fail with `403` and `x-deny-reason: host_not_allowed`. To reach more hosts, edit one of your own environments and choose **Limited** with your own **Allowed domains**, or **Full**; an organization-shared environment is read-only here and changed by an Owner under **Cloud environments** in admin settings. See [[claude-code-on-the-web]].
- **Connectors.** All your claude.ai connectors are included by default, and Claude can use every tool in them, writes included, without asking. Remove the ones you don't need. Servers added locally with `claude mcp add` aren't available unless you add them as connectors or, for a single-repository routine, commit them in `.mcp.json` (see [[mcp]]).

### Triggers

A routine can combine any number of these:

**Schedule.** Choose hourly, daily, weekdays or weekly, entered in your local time. A run exactly on the hour can start several minutes late, so pick a few minutes past. For a custom cron, select **Custom** in the edit dialog or run `/schedule update`; a bare five-field expression is read in UTC unless it starts with a `CRON_TZ=` prefix. Expressions more frequent than hourly are rejected. A one-off run fires once at a timestamp (for example `/schedule tomorrow at 9am, summarize yesterday's merged PRs`), then turns itself off and shows as **Completed**; to rerun it, set a new time in the edit dialog. One-off runs count against the same hourly limits as other scheduled runs.

**Frequency.** The **New scheduled task** dialog's frequency menu also offers **One-time** and **Custom** (a cron schedule), so a cloud task can run once (v2.1.334+). Unlinking a GitHub account no longer turns off members' own scheduled tasks on its repositories; tasks that run under Claude's agent identity are still turned off.

**API.** Add this on the web only (token and trigger can't be managed from the CLI): edit the task → **Add another trigger** → **API** → **Generate token**. The token is shown once, is scoped to that one task, and can be regenerated or deleted (deleting removes the API trigger). The trigger takes effect as soon as the token exists, without **Save changes**.

```bash
curl -X POST https://api.anthropic.com/v1/claude_code/routines/trig_01ABCDEFGHJKLMNOPQRSTUVW/fire \
  -H "Authorization: Bearer sk-ant-oat01-xxxxx" \
  -H "anthropic-beta: experimental-cc-routine-2026-04-01" \
  -H "anthropic-version: 2023-06-01" \
  -H "Content-Type: application/json" \
  -d '{"text": "Sentry alert SEN-4521 fired in prod. Stack trace attached."}'
```

The response carries `claude_code_session_id` and `claude_code_session_url`. The optional `text` arrives as a literal string wrapped in a `<routine-fire-payload>` block marked as untrusted data. Claude acts on it only if the routine's prompt says to, for example "Investigate the alert described in the routine-fire-payload block". **Run now** text on the web is wrapped the same way. The `/fire` endpoint is for claude.ai users only and uses a dated beta header; the two most recent previous header versions keep working.

**GitHub.** The Claude GitHub App must be installed on the repository (`/web-setup` alone doesn't install it). Configure the trigger on the web, or with `/schedule add a GitHub trigger to my nightly review for pull requests opened in acme/webapp`. The CLI route needs Claude Code v2.1.225 or later and the app installed first. It supports **Pull request**, **Release** and **Issue** events, either one action (for example `pull_request.opened`) or all actions. PR filters are author, title, body, base branch, head branch, labels, is draft and is merged. Operators are equals, contains, starts with, is one of, is not one of, and matches regex. `matches regex` must match the whole value, so write `.*hotfix.*`. Every event starts a new session. Events beyond the per-task and per-account hourly caps are dropped until the window resets. Two PR updates produce two independent sessions.

### Manage

- Web detail page: **Run now**, an on/off switch at the top to pause or resume, **Edit** and **Delete** in the menu next to the routine's name, and run history.
- CLI: `/schedule list`, `/schedule update`, `/schedule run`, or ask something like `/schedule why did my nightly review do nothing this morning?`.
- **History** rows end with **Error** (failed) or **Cancelled** (session archived), or nothing when it succeeded. These say how the session ended, not whether the work was done, so open the run and read the transcript. Under **History**, warnings starting "The last run" or "This didn't run" (concurrent-task limit for you or your organization, unavailable environment, blocked access, temporary problem, missing repository or branch, rejected settings, usage limit) clear once a later run starts.
- If a task's model requires usage credits on your plan, claude.ai can skip the next run and turn the task off. Turn it back on from its detail page to use usage credits, or change its model first.
- `/schedule why did my nightly review do nothing this morning?` lists recent runs and reads a run's log (Claude Code v2.1.227 or later).
- A run in a project can continue a thread and keeps that thread's permission mode.

### Limits and troubleshooting

- Tasks draw on subscription usage. Organizations with usage credits turned on can keep running on metered overage; the hourly limits below have no overage.

| Action | Limit |
|---|---|
| Scheduled runs, including one-off | 100 per hour per account (the run waits) |
| **Run now**, API fires, rerunning a one-off | 30 per hour per task (shared by all three) |
| **Run now** and rerunning a one-off | 100 per hour per account |
| API fires | 100 per hour per account, counted separately |
- When the owner's GitHub connection is missing or expired, a task skips runs for up to 72 hours and resumes once you reconnect; after that it turns off until you re-enable it.
- While your subscription is paused, tasks are on hold; turn them back on afterwards.
- `/schedule` is hidden (`Unknown command: /schedule`) when you are signed in with an API key, profile or cloud provider (claude.ai login is required; an API key or profile shows a Claude for Enterprise message instead) or your organization has disabled routines. Signed out, it says to run `/login`; inside a cloud session it says it isn't available there; with cloud sessions disabled by policy it shows `Cloud sessions are disabled by your organization's policy`. With custom roles on Enterprise you also need a role with the scheduled tasks permission under **Remote sessions**. Owners control the **Scheduled tasks** toggle under Organization settings > Capabilities > Remote sessions; turning it off stops existing tasks and blocks new ones. On Team and Enterprise this one toggle governs both the preview and the generally available kind; an Owner can't allow one and block the other.

## Desktop scheduled tasks

Local tasks need Claude Desktop 1.1.5368 or later. In the Desktop Code tab → **Scheduled** → **New task**, turn on **Only on this computer** (or pick **Local** in the full-page form), choose a local folder, then set a name, description, instructions (with permission mode, model, working folder and an optional worktree toggle) and a schedule (Manual, Hourly, Daily, Weekdays or Weekly). For other intervals, ask Claude in a local Desktop session.

- The app checks the schedule every minute while it is open and the computer is awake; a run during sleep is skipped (turn on **Keep computer awake** to prevent idle sleep). Each task gets a deterministic delay of a few minutes. The **Scheduled** sidebar group and a task's **History** show skipped runs and why.
- Name becomes a unique lowercase kebab-case folder name. The forms offer Hourly, Daily, Weekdays and Weekly; **Manual** and **Custom** (a cron in local time, hourly or slower, days and months as numbers, Sunday is `0`) are in the **Edit** form. Claude can set 30-minute or one-off schedules when asked in a session.
- With **Only on this computer** on and an organization model set in managed settings, the model menu reads **Default** plus that model's name (**Default · Set by admin** where Desktop can't name it); keeping **Default** starts runs with the organization's model. If a task's model requires usage credits on your plan, Desktop can skip its runs, including **Run now**; switch the model or continue with usage credits from the task's detail page.
- A local one-time task that has already run is hidden from the **Scheduled tasks** page until you choose **Include completed** from the sort icon above the list.
- Runs use your working directory state, including uncommitted changes, unless you select **Worktree** in the task's **Edit** form (Git folders only).
- After the app starts or the computer wakes, it runs **one** catch-up for the most recent miss within the last seven days. Add time guards to prompts that care about timing.
- Runs in Manual mode stall on permission prompts. Click **Run now** once and choose "always allow" for each tool the task needs. MCP tools marked `requiresUserInteraction` stall on every run.
- The prompt is stored in `~/.claude/scheduled-tasks/<task-name>/SKILL.md`. A task can change its own schedule or prompt with the `update_scheduled_task` MCP tool after you click **Run now** and approve the call each time. Deleting a task archives its sessions and leaves the folder on disk (under `CLAUDE_CONFIG_DIR` if set).

See [[desktop-app]] for the Desktop app itself.

## `/loop` and session-scoped tasks

`/loop` is a bundled skill that repeats a prompt while the session is open:

| Input | Behaviour |
|---|---|
| `/loop 5m check the deploy` | Fixed interval (`s`/`m`/`h`/`d`, rounded to a clean cron step, minimum one minute) |
| `/loop check whether CI passed and address any review comments` | Claude picks a delay between 1 minute and 1 hour after each iteration |
| `/loop` | Built-in maintenance prompt at a dynamic interval: continue unfinished work, tend the branch's PR, then run cleanup passes |

- A skill can be the prompt (`/loop 20m /review-pr 1234`), but only if Claude is allowed to invoke it. Built-in commands, `disable-model-invocation` skills and MCP prompts arrive as plain text.
- To replace the maintenance prompt, write `.claude/loop.md` (project, takes precedence) or `~/.claude/loop.md`. Edits apply on the next iteration, and content past 25,000 bytes is truncated.
- To stop a self-paced loop, press `Esc` on an empty prompt while it waits (or `Ctrl+C` while Claude is idle, except when attached to a background session). Claude can also end it by calling `ScheduleWakeup` with `stop: true`.
- From v2.1.319, a self-paced loop ends when an iteration finishes without rescheduling or stopping. Set `CLAUDE_CODE_LOOP_KEEPALIVE=1`, or use an earlier version, to get one fallback wakeup about 20 minutes later instead; the loop then ends if that iteration doesn't reschedule either.
- A fixed-interval loop such as `/loop 5m` is cancelled by asking Claude; `Esc` and `Ctrl+C` don't stop it, and it expires after 30 days while its session keeps running (Claude Code says when it ends; a loop created before v2.1.330 still ends at 7 days). `/tasks` lists the session's scheduled tasks, `/loop` wakeups and goal, and `x` stops one after asking.
- A scheduled task or `/loop` asks before running a skill that declares `allowed-tools` or hooks; add `Skill(name)` to `permissions.allow` to run it unattended. In cloud sessions a `/loop` timer stops with its container.
- When attached to a background session, press `Ctrl+C` twice on an empty prompt to detach while a self-paced loop keeps running (v2.1.295 or later). A self-paced loop in a background session stops if its wakeup comes due while the process isn't running, for example after a crash; reply to the session to ask Claude to continue.
- Dynamic intervals and the maintenance prompt work on every provider and with feature-flag fetching off; on Bedrock, Claude Platform on AWS, Google Cloud's Agent Platform, Foundry or with fetching off they need v2.1.248 or later. Each maintenance run goes through your session's permission checks before pushing or deleting.
- In dynamic mode, Claude may use the Monitor tool to stream a background script's output instead of polling.

**One-time reminders:** say "remind me at 3pm to push the release branch" or "in 45 minutes, check whether the integration tests passed". The task runs once and then deletes itself.

**Tools behind it:** `CronCreate` (5-field cron, prompt, recurring or once), `CronList` and `CronDelete` (by 8-character ID). A session holds up to 50 tasks.

**How tasks fire:**
- Due tasks run between your turns, never mid-response, in local time. Missed fires are not caught up. A task fires once when Claude becomes idle.
- **Jitter:** a recurring task runs late by up to half the gap to its next run, at most 30 minutes (10-minute tasks 0 to 5 minutes late, 30-minute 0 to 15, hourly or slower 0 to 30). Evenly spaced tasks get the same delay every run. A task written `*/5 * * * *` (what `/loop 5m` creates) is never delayed and instead starts 4 minutes 45 seconds after the previous run. One-shots set for `:00` or `:30` fire up to 90 seconds early. Pick minutes like `3 9 * * *` for tighter timing.
- **Next run:** the row under a `CronCreate` call and `CronList` results show `next run <time>` (Claude Code v2.1.299 or later).
- **Expiry:** recurring tasks run up to 30 days while their session keeps running, with a note when they end; tasks created before v2.1.330 still end at 7 days. Choosing "Exit and stop tasks" at exit ends the session's scheduled tasks so they don't run again on `--resume`. In new signed-in sessions, most tasks saved by earlier versions need scheduling again, though `--resume` of their own session still runs them.
- **Cron syntax:** `*`, values, `*/15`, ranges and lists. `L`, `W`, `?` and names like `MON` are not supported. If both day fields are set, a date matches when either one matches.
- Starting a new conversation clears all tasks. `--resume` or `--continue` restores unexpired `CronCreate` tasks (not expired recurring ones or passed one-shots) but not a self-paced `/loop`, and doesn't fire runs missed in the meantime. Background Bash commands and monitors aren't restarted. Backgrounding the session carries `/loop` tasks over (see [[worktrees-and-background-work]]).
- With feature-flag fetching off, a task you ask to keep across sessions is saved to the project's `.claude/scheduled_tasks.json` (a symlinked `.claude` or file is an error). To run a saved task in another folder, such as a new worktree, create it again there.

To disable the scheduler, set `CLAUDE_CODE_DISABLE_CRON=1`; `CronCreate` and `/loop` become unavailable and tasks stop firing, though `CronList` and `CronDelete` stay available while `.claude/scheduled_tasks.json` holds tasks.
