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
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
valid_until: 2027-03-25
aliases: [projects, claude-code-projects, project-threads, coordinator-conversation, continue-as-a-project]
---

# Claude Projects

A project is one ongoing conversation where Claude acts as the Project coordinator for a stream of related work: you send tasks, and it starts a **thread** for each. Threads run in parallel; each is a cloud session ([[claude-code-on-the-web]]) that keeps going with your laptop closed unless you let Claude run it on your computer through Remote Control ([Run a thread on your computer](#run-a-thread-on-your-computer)).

**Availability**: public beta on Pro, Max, Ultra, Team and Enterprise (Enterprise seats other than Lite); if **Projects** isn't in the sidebar, check under **More**. On Pro, Max and Ultra the rollout is gradual, so otherwise join the waitlist. On Team and Enterprise an Owner must turn it on ([below](#turn-projects-on-for-an-organization)). Enterprise Standard and Chat seats use **Projects** at claude.ai, since their seat has no Code tab. Projects live at claude.ai/code, the desktop app's Code tab ([[desktop-app]]) and the Claude mobile app, not in the terminal CLI, the VS Code extension or the JetBrains plugin. The CLI's `claude project` command is unrelated. **Classic projects** (the earlier kind in claude.ai chat and Cowork) group conversations and files without threads or a coordinator; turning the **Project coordinator** toggle off in the New project dialog creates one.

### Turn Projects on for an organization

An Owner turns on three settings in order: **Cloud sessions** (Organization settings > Claude Code), **Chat and Cowork unified** (Capabilities), then **Project coordinator** (Projects). Confirm at claude.ai/code/projects/browse by looking for **New project**. Not available to organizations with HIPAA, Zero Data Retention, customer-managed encryption keys or some custom data retention. Members on custom roles need the Chat, Code execution and file creation, Chat and Cowork unified, Projects, Claude Code and Claude Code cloud sessions permissions. With **Project coordinator** off, members can open, read, pause, archive and delete projects but not send messages or start threads, cloud scheduled tasks in projects skip runs, and running threads aren't interrupted. Members keep their classic projects and can upgrade one from its page (the original is archived and restorable).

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

Prerequisites: a Pro, Max, Ultra or Team plan, or an Enterprise seat other than Lite, with a **New project** button at claude.ai/code/projects/browse. For code work: repositories on github.com (not GitHub Enterprise Server, GitLab or Bitbucket), push access from your connected GitHub account, and the Claude GitHub App installed on each repository. A `/web-setup` token is not enough for project threads. Organizations that enforce SAML SSO need the Claude app authorized before their private repositories appear.

- **From scratch**: **Projects** (or under **More**) → **New project** (or claude.ai/code/projects/browse). **What do you want to work on?** (becomes the goal) and **Context** (repositories, files, folders, Google Drive folders, added with **+**) are optional; leave the **Project coordinator** toggle on if shown. On your first project Claude may take a turn right away, exploring the repository or posting **Setup recommendations** (repositories and scheduled tasks, each on by default) you confirm with **Update setup**.
- **From a cloud session** (Pro, Max and Ultra; Team and Enterprise don't see it): in its sidebar menu choose **Continue in project**, then **Continue as new project** or an existing project. The original session stays in your list and a session mid-turn keeps running. A session on your machine gets the same menu once Remote Control connects it, unless **Require trusted devices** is on. Otherwise describe the work in the project, or push the branch, add its repository and give Claude the branch name.
- **Move a chat or cloud session**: **Move to project** in its menu (rolling out gradually on Pro, Max and Ultra) continues it as a thread from a copy; the original is archived (a chat's original can be deleted but not unarchived).

Before a first batch, write project instructions and send one small task to see how threads report.

## Standing context

| Context | Carries | Set it in |
|---|---|---|
| Project memory | Requirements, decisions and pitfalls as files; every cloud thread reads the `MEMORY.md` index at start | Ask Claude to remember or forget; read the files, or delete any except `MEMORY.md`, in **Project settings > Memory** |
| Project instructions | Text sent to each new thread and the coordinator, up to 16,000 characters | **Project settings > General > Project instructions** |
| Repositories, files, environment | Repos every thread clones, files under `/mnt/project-files`, the cloud environment | **Project settings > Environment**; files and folders in the **Context** tab |

Project memory is separate from local auto memory and from repository `CLAUDE.md` files ([[claude-md-and-memory]]). Keep repo-specific rules in `CLAUDE.md` and project-wide notes in memory. Settings changes reach new threads only.

**Repositories**: add the one or two most tasks touch and name the rest in instructions; a thread can add another repository to itself mid-task (same prerequisites, not inherited by later threads). A project needs no repository at all: threads can research, write documents and run code in their sandbox, delivering files to the **Context** tab. Cloud threads start with each repository's root `CLAUDE.md`, `.claude/CLAUDE.md` and `.claude/rules/` files (path-specific rules don't load at the start) and load its skills, agents and commands under `.claude/`, but not `.mcp.json` servers or `.claude/settings.json` permission rules, hooks and `env`. Skills, agents and commands are skipped in threads started before October 1, 2026, in threads started before December 8, 2026 when a repository name other than `.github` or `.permissions` starts with a dot, and in self-hosted environments (add them to the runner image). Use claude.ai connectors for MCP (the coordinator itself has none; a thread gets those its environment's network access allows), enable plugins and skills for your claude.ai account (plugins at claude.ai/customize/plugins), set variables and network secrets in the cloud environment, or run the thread on your computer.

**Tools in threads**: cloud threads get nothing from your machine; install CLI tools in the environment's setup script. Threads use a default environment until you pick one; environment details are on [[claude-code-on-the-web]]. Approve tool calls inside each thread (threads run in auto mode when available), since repository permission rules don't apply.

### Run a thread on your computer

For a local database, device emulator or API behind your VPN, choose **Work locally** from the **+** menu (**Work in a local folder** in the desktop app), or say so in the message. The thread is a Claude Code session in a folder on that machine through Remote Control: it uses that machine's files, tools, MCP servers, settings, hooks and permission rules instead of the cloud environment, and starts with project instructions but not memory files. In the desktop app turn on **Let your phone and claude.ai start sessions here** under Settings and add the folder; for a terminal host run `claude remote-control`. For a folder outside **Folders Claude can use without asking** in **Project settings > Environment**, Claude asks you to allow it on a card (with an optional **Worktree**). The thread runs in auto mode; to use another mode, pass `--settings` with a file that sets `disableAutoMode` to `"disable"`, then `permissions.defaultMode` can pick one. **Keep this computer awake for Remote Control** in Settings stops it sleeping. It needs Claude Code v2.1.302 or later; on Team and Enterprise an Owner must first turn on Remote Control for the organization.

## Steering and pull requests

Claude routes each message: quick questions answered in place, new work to a new or matching thread, unrelated tasks to separate threads. Tell it how to run the project in plain words ("run at most two threads", "propose threads first", "don't open a PR until I've seen the plan"); it saves these to memory as preferences, not hard caps.

A cloud thread branches from the default branch, opens a pull request when asked or for a concrete fix, then watches it with auto-fix on, pushing CI fixes and answering review comments. Thread cards offer **Resolve conflicts**, **Fix CI**, **Address comments**, **Merge it**, **Review PR** and **Create PR**.

Models: set **Threads** (model and effort for new threads) and **Coordinator** (model) in **Project settings > General**. Threads compact automatically.

## Usage and limits

Projects use your plan faster than a single session: each running thread is a full session, the coordinator spends tokens, and threads watching a PR wake on CI failures and comments. A thread at the plan limit waits and resumes when the limit resets (routine-started threads stop instead); usage credits extend it only if you enabled them ([[costs-and-usage]]). **Project settings > Usage** shows tokens by thread. An idle project uses your plan only when something wakes it: a scheduled task, a watched PR or a thread waiting on a limit.

**Pause** (in **Project settings > Advanced**) interrupts the conversation and every running cloud thread and blocks new threads, scheduled runs and messages until **Resume**. **Archive** and **Delete** are in the project's sidebar menu: Archive hides the project and archives its cloud threads (**Unarchive** from the Projects page, then tell Claude what to pick up); Delete removes threads, memory and files and turns off scheduled tasks, but not pushed branches or PRs. A thread on your computer keeps running after pause or archive; click the laptop icon in its header and select **Disconnect**.

Other limits: a thread idle longer than the prompt cache lifetime re-reads its whole conversation on a follow-up (start a fresh thread for new work). **Continue threads automatically when usage limits reset** in **Project settings > General** can be turned off. Cloud sandboxes pause between turns and may resume from a fresh clone, so ask Claude to commit and push long work. Threads can't move between projects, and a project can't be shared.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Several threads guessed or stalled | Ask Claude to list each thread's assumptions, resolve bad ones, fix instructions or environment once, retry with one thread |
| "Claude's replies aren't getting through" banner | **Restart Claude** on the banner or in **Project settings > Advanced** |
| "Couldn't start the session — Claude doesn't have GitHub access…" | Install or relink the Claude GitHub App on that repository, then **Check again** |
