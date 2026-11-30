---
title: Claude Projects
type: how-to
tldr: "One chat that runs parallel cloud threads"
sources:
  - raw/docs/official/claude-projects.md
  - raw/docs/official/claude-code-on-the-web.md
  - raw/docs/official/cloud-environments.md
  - raw/docs/official/mobile.md
  - raw/docs/official/platforms.md
related: ["[[claude-code-on-the-web]]", "[[routines-and-scheduling]]", "[[worktrees-and-background-work]]", "[[slack-and-claude-tag]]", "[[desktop-app]]", "[[agent-teams]]"]
created: 2026-09-25
updated: 2026-11-30
confidence: high
last_verified: 2026-11-30
valid_until: 2027-03-25
aliases: [projects, claude-code-projects, project-threads, coordinator-conversation, continue-as-a-project]
---

# Claude Projects

A project is one ongoing conversation where Claude acts as coordinator for a stream of related work: you send tasks, and it starts a **thread** for each. Threads are usually cloud sessions ([[claude-code-on-the-web]]) that run in parallel and keep going with your laptop closed; a thread that needs your computer can run there through Remote Control ([Run a thread on your computer](#run-a-thread-on-your-computer)).

**Availability**: public beta on Pro, Max and Ultra, rolling out gradually; if **Projects** isn't in the sidebar, check under **More** and otherwise join the waitlist. Not on Team or Enterprise yet, and no organization-level controls during the beta. Projects live at claude.ai/code, the desktop app's Code tab ([[desktop-app]]) and the Claude mobile app, not in the terminal CLI or through Bedrock, Agent Platform or Foundry. The CLI's `claude project` command is unrelated.

## When to use one

Use a project when a goal outlasts one session and keeps producing tasks, such as one change across many repositories, a migration bigger than a session, or document work on uploaded files. Use something else for:

- One task that fits a session: a plain cloud session.
- Work where every task needs your machine: local sessions or agent view ([[worktrees-and-background-work]]).
- A recurring job with no conversation around it: a cloud scheduled task ([[routines-and-scheduling]]).
- Several people steering Claude together in Slack: Claude Tag ([[slack-and-claude-tag]]). A project belongs to one user and can't be shared.

## Parts of a project

- **Project conversation**: one long-running coordinator session. It sees what threads report, not each step, and works from recent messages, recent threads and project memory rather than its full history.
- **Threads**: separate sessions, each with its own context window, one piece of work, its own branch, and a pull request when the work calls for one. A permission prompt waits inside its thread; approving in the project conversation doesn't reach it.
- **Overview pane**: a **Threads** tab grouped as Ready for review, Waiting on you, Working, Landing, Idle and Resolved (threads auto-resolve after a week without activity), plus a **Context** tab (uploaded and produced files; beside **Threads**). Reopen a closed pane with the side panel button at the top right of the project; scheduled tasks are under the **+** after the tabs.

## Create a project

Prerequisites for code work: repositories on github.com (not GitHub Enterprise Server, GitLab or Bitbucket), push access from your connected GitHub account, and the Claude GitHub App installed on each repository. A `/web-setup` token is not enough for project threads. Organizations that enforce SAML SSO need the Claude app authorized before their private repositories appear.

- **From scratch**: **Projects** (or under **More**) → **New project** (or claude.ai/code/projects/browse). **What do you want to work on?** (becomes the goal) and **Context** (repositories, files, folders, Google Drive folders, added with **+**) are optional. On your first project Claude may take a turn right away, exploring the repository read-only or posting **Setup recommendations** (repositories, scheduled tasks, threads) you confirm with **Update setup**.
- **From a cloud session**: in its sidebar menu choose **Continue in project**, then **Continue as new project** or an existing project. The original session stays in your list; a session mid-turn keeps running unless you started from the **Set up project** banner, which stops it. A session on your machine gets the same menu once Remote Control connects it, unless **Require trusted devices** is on.

Before a first batch, write project instructions and send one small task to see how threads report.

## Standing context

| Context | Carries | Set it in |
|---|---|---|
| Project memory | Requirements, decisions and pitfalls as files; every cloud thread reads the `MEMORY.md` index at start | Ask Claude to remember or forget; **Project settings > Memory** |
| Project instructions | Text sent to each new thread and the coordinator, up to 16,000 characters | **Project settings > Memory > Project instructions** |
| Repositories, files, environment | Repos every thread clones, files under `/mnt/project-files`, the cloud environment | **Project settings > Environment**; **Context** tab → **Add context** |

Project memory is separate from local auto memory and from repository `CLAUDE.md` files ([[claude-md-and-memory]]). Keep repo-specific rules in `CLAUDE.md` and project-wide notes in memory. Settings changes reach new threads only.

**Repositories**: add the one or two most tasks touch and name the rest in instructions; a thread can add another repository to itself mid-task (same prerequisites, same GitHub owner as existing ones, not inherited by later threads). A project needs no repository at all: threads can research, write documents and run code in their sandbox, delivering files to the **Context** tab. Cloud threads start with each repository's root `CLAUDE.md`, `.claude/CLAUDE.md` and `.claude/rules/` files (path-specific rules don't load at the start) and load its skills, agents and commands under `.claude/`, but not `.mcp.json` servers or `.claude/settings.json` permission rules, hooks and `env`. Skills, agents and commands are skipped in threads started before October 1, 2026, when any repository name starts with a dot (such as `.github`), and in self-hosted environments (add them to the runner image). Use claude.ai connectors for MCP (the coordinator itself has none), enable plugins and skills for your claude.ai account (plugins at claude.ai/customize/plugins), set variables and network secrets in the cloud environment, or run the thread on your computer.

**Tools in threads**: cloud threads get nothing from your machine; install CLI tools in the environment's setup script. Threads use a default Anthropic-hosted environment until you pick one; environment details are on [[claude-code-on-the-web]]. Approve tool calls inside each thread (auto mode helps), since repository permission rules don't apply.

### Run a thread on your computer

For a local database, device emulator or API behind your VPN, choose **Work locally** from the **+** menu (**Work in a local folder** in the desktop app), or say so in the message. If it is greyed out with a note about trusted devices, **Require trusted devices** is on and the thread can't run there. The thread is a Claude Code session in a folder on that machine through Remote Control: it uses that machine's files, tools, MCP servers, settings, hooks and permission rules instead of the cloud environment, and starts with project instructions but not memory files. In the desktop app turn on **Let your phone and claude.ai start sessions here** under Settings and add the folder; for a terminal host run `claude remote-control`. For a folder outside **Folders Claude can use without asking** in **Project settings > Environment**, Claude asks you to allow it on a card (with an optional **Worktree**). The thread runs in auto mode; to use another mode, pass `--settings` with a file that sets `disableAutoMode` to `"disable"`, then `permissions.defaultMode` can pick one. **Keep this computer awake for Remote Control** in Settings stops it sleeping. It needs Claude Code v2.1.280 or later.

## Steering and pull requests

Claude routes each message: quick questions answered in place, new work to a new or matching thread, unrelated tasks to separate threads. Tell it how to run the project in plain words ("run at most two threads", "propose threads first", "don't open a PR until I've seen the plan"); it saves these to memory as preferences, not hard caps.

A cloud thread branches from the default branch, opens a pull request when asked or for a concrete fix, then watches it with auto-fix on, pushing CI fixes and answering review comments. Thread cards offer **Resolve conflicts**, **Fix CI**, **Address comments**, **Merge it**, **Review PR** and **Create PR**.

Models: a new project runs Opus everywhere, medium effort for threads and low for the coordinator; change **Threads** (model and effort for new threads) and **Coordinator** (model) in **Project settings > General**.

## Usage and limits

Projects use your plan faster than a single session: each running thread is a full session, the coordinator spends tokens, and threads watching a PR wake on CI failures and comments. The hard cap is 200 new threads per day across projects. A thread at the plan limit waits and resumes when the limit resets (routine-started threads stop instead); usage credits extend it only if you enabled them ([[costs-and-usage]]). **Project settings > Usage** shows tokens by thread. An idle or archived project uses nothing.

**Pause** (in **Project settings > Advanced**) stops everything; **Archive** hides the project; **Delete** removes threads, memory and files and turns off scheduled tasks, but not pushed branches or PRs.

Other limits: on Pro, Max and Ultra within plan limits the prompt cache lasts an hour, so a thread idle longer re-reads its whole conversation on a follow-up (start a fresh thread for new work). **Continue threads automatically when usage limits reset** in **Project settings > General** can be turned off. Cloud sandboxes pause between turns and may resume from a fresh clone, so ask Claude to commit and push long work. Threads can't move between projects.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Several threads guessed or stalled | Ask Claude to list each thread's assumptions, resolve bad ones, fix instructions or environment once, retry with one thread |
| "Claude's replies aren't getting through" banner | **Restart Claude** on the banner or in **Project settings > Advanced** |
| "Couldn't start the session — Claude doesn't have GitHub access…" | Install or relink the Claude GitHub App on that repository, then **Check again** |
