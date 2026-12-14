---
title: Tools Reference
type: reference
tldr: "Built-in tools, prompts, and key behaviors"
sources:
  - raw/docs/official/tools-reference.md
  - raw/docs/official/env-vars.md
  - raw/docs/official/code-mode.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[permissions-and-modes]]", "[[how-claude-code-works]]", "[[subagents]]", "[[hooks]]", "[[mcp]]", "[[environment-variables]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [built-in-tools, tool-names, claude-code-tools, tool-permissions]
---

# Tools Reference

Built-in tools are the actions Claude takes. The tool names below are the exact strings used in permission rules, subagent `tools` lists, `--allowedTools`/`--disallowedTools`, skill `allowed-tools` and hook matchers. Add more tools through MCP servers ([[mcp]]). Skills run through the existing `Skill` tool and add no tool entries.

**Reading the Prompts column.** Whether the tool asks first in Manual mode for paths inside the working directory. File tools marked No (`Read`, `Grep`, `Glob`) still prompt outside the working and additional directories, apart from files Claude Code itself needs. `Bash` is Yes, but a built-in set of read-only commands runs without a prompt. On Pro, Max and Team plans sessions start in auto mode, where a classifier decides most of this ([[permissions-and-modes]]).

## Tool list

| Tool | What it does | Prompts |
| :--- | :--- | :--- |
| **Files and code** | | |
| `Read` | Read files, images, PDFs, notebooks | No |
| `Write`, `Edit` | Create or overwrite a file; exact string replacement in a file | Yes |
| `NotebookEdit` | Modify Jupyter notebook cells | Yes |
| `Glob`, `Grep` | Find files by name pattern; search file contents with ripgrep (both absent by default on macOS, Linux, WSL) | No |
| `LSP` | Definitions, references, type errors via a language server | No |
| **Shell** | | |
| `Bash` | Run shell commands | Yes |
| `PowerShell` | Run PowerShell commands natively | Yes |
| `Monitor` | Run a background command or WebSocket and feed each event to Claude | Yes |
| **Web** | | |
| `WebFetch`, `WebSearch` | Fetch a URL and extract content with a prompt; web search returning titles and URLs | Yes |
| **Agents and orchestration** | | |
| `Agent` | Spawn a subagent (or a teammate when agent teams are on) | No |
| `SendMessage` | Message a teammate, a resumable subagent, or another local session | No |
| `ListAgents` | List agents and sessions Claude can message | No |
| `TaskStop` | Stop a background task, teammate or named agent | No |
| `SubagentHandback` | Deliver a subagent's final report to whichever conversation receives its result; provided only in auto mode, to locally run non-fork subagents, after classifier review (v2.1.271+) | No |
| `Workflow` | Run a dynamic workflow script across many subagents | Yes |
| `Skill` | Run a skill in the main conversation | Yes |
| `REPL` | Runs the JavaScript Claude writes in Code Mode (see below); only available when Code Mode is on | No |
| **Planning and interaction** | | |
| `AskUserQuestion`, `EnterPlanMode` | Ask multiple-choice questions; switch to plan mode | No |
| `ExitPlanMode` | Present a plan for approval and leave plan mode | Yes |
| `EnterWorktree` | Create or enter a git worktree; prompts only for a `path` outside `.claude/worktrees/`; removed once `permissions.blockWritesOutsideWorkingDirectories` is on | Some worktrees |
| `ExitWorktree` | Leave the worktree session | Yes on v2.1.327+, to remove a worktree Claude Code can't check or that holds work at risk |
| **Task tracking** | | |
| `TaskCreate`, `TaskGet`, `TaskList`, `TaskUpdate` | Session task list (see availability below) | No |
| `TodoWrite` | Checklist alternative when `CLAUDE_CODE_ENABLE_TASKS=0` | No |
| **Scheduling** | | |
| `CronCreate`, `CronDelete`, `CronList` | Session-scoped scheduled prompts | No |
| `ScheduleWakeup` | Pick the next iteration time of a self-paced `/loop` (1 minute to 1 hour) | No |
| `RemoteTrigger` | Create, update, run, list cloud scheduled tasks; backs `/schedule` | Some actions (creating, changing or running a task prompts on v2.1.317+) |
| **MCP** | | |
| `ListMcpResourcesTool`, `ReadMcpResourceTool` | List and read MCP resources | No |
| `ToolSearch` | Load deferred tools when tool search is on | No |
| `WaitForMcpServers` | Wait for servers still connecting (only when tool search is off) | No |
| **claude.ai plugins and skills** | | |
| `ListPlugins`, `ListSkills`, `SearchPlugins`, `SearchSkills` | List or search the plugins and skills enabled for your claude.ai account; cloud sessions and the desktop app only, not third-party providers | No |
| `SuggestPluginInstall`, `SuggestSkills`, `propose_skills` | Show a card of plugins or skills to add, or of proposed skills to review and save; `propose_skills` appears in some cloud sessions such as Cowork | No |
| **Output and delivery** | | |
| `Artifact` | Publish HTML or Markdown as a private claude.ai page (Pro, Max, Ultra, Team or Enterprise) | Yes |
| `SendUserFile` | Send files to your device (Remote Control or cloud sessions) | No |
| `PushNotification` | Desktop notification, plus phone push over Remote Control | No |
| `ShareOnboardingGuide` | Upload `ONBOARDING.md` for `/team-onboarding` | No |
| `ReportFindings`, `SendFeedback` | Structured code-review findings; draft a feedback report you review before sending | No |
| `EndConversation` | End the session in rare abuse cases or an explicit demo | No |

Cloud-backed tools (`PushNotification`, `RemoteTrigger`, `SendUserFile`, `Monitor`, `SendFeedback`, `EndConversation`) are unavailable on Amazon Bedrock, Google Cloud's Agent Platform and Microsoft Foundry. `/mcp` gives exact MCP tool names. The advisor is a server tool with no name usable in rules.

## Rule formats

| Rule | Applies to |
| :--- | :--- |
| `Bash(npm run *)` | Bash, Monitor |
| `PowerShell(Get-ChildItem *)` | PowerShell |
| `Read(~/secrets/**)` | Read, Grep, Glob, LSP |
| `Edit(/src/**)` | Edit, Write, NotebookEdit |
| `Skill(deploy *)` | Skill |
| `Agent(Explore)` | Agent |
| `WebFetch(domain:example.com)` | WebFetch |
| `WebSearch` | WebSearch (no specifier) |

To match all uses of another tool, such as `ExitPlanMode`, write its name without parentheses. An `Edit(...)` allow rule also grants read on that path; a `Read(...)` deny rule also blocks Edit and Write there. Hook `matcher` fields use bare tool names ([[hooks]]).

## Bash

- Each command runs in a separate process. A main-session `cd` carries over only from a foreground command that exits 0 and ends inside the project or an added directory; otherwise Claude Code resets to the project directory. Set `CLAUDE_BASH_MAINTAIN_PROJECT_WORKING_DIR=1` to reset every time. Subagents never carry `cd` over.
- Exports don't persist between commands. Activate virtualenvs before launch, or set `CLAUDE_ENV_FILE` (or populate it from a SessionStart hook). Claude Code starts a non-interactive shell, sources `~/.zshrc` (Zsh) or `~/.bashrc` (Bash), and applies the aliases, functions and shell options it captures to Bash commands.
- **Timeouts:** Claude passes a per-call `timeout`. `BASH_DEFAULT_TIMEOUT_MS` defaults to two minutes and `BASH_MAX_TIMEOUT_MS` caps requests at ten.
- **Output:** a valid result arrives inline up to about 30,000 characters; beyond that Claude gets a file path plus a preview of up to 2,000 characters (the start of the output, or its start and end in some cloud sessions). A failure arrives inline up to about 10,000 characters as a head-and-tail excerpt. `BASH_MAX_OUTPUT_LENGTH` (max 150,000) sizes the read-back window; the `bashOutputMaxChars` setting (up to 128,000) sizes the inline ceiling too. Exit code 1 counts as valid only for `grep`, `rg`, `egrep`, `fgrep`, `find`, `diff`, `test`, `[`, `git diff` and `git grep`.
- **Background:** `run_in_background: true` starts a background task, listed and stopped in `/tasks`; Claude reads its output file with `Read`, and `taskOutputMaxChars` and `TASK_MAX_OUTPUT_LENGTH` have no effect. A command that hits its timeout moves to the background unless it starts with `sleep`. In an interactive session a background subagent's command can move after 3 minutes, before its timeout. A foreground subagent's commands stop at its final response. A `-p` run can wait after its result for a command the main conversation started, and stops commands a background subagent started when it exits.
- **Windows:** Bash treats backslashes as Git Bash does (v2.1.340+), so a `PreToolUse` hook that doubles them isn't needed and makes Bash refuse most such commands (v2.1.341+); check skills and instructions for two backslashes in a row. Commands that write, move or delete shortcuts (`.lnk`) and system files ask first.
- A `grep` or `diff` that was killed is not reported as "No matches found" or "Files differ" (v2.1.340+).
- **Memory cap (Linux, WSL):** `CLAUDE_CODE_TOOL_MEMORY_LIMIT=4G` caps Bash, PowerShell and Monitor commands together through a cgroup. The kernel kills an over-limit command silently.

## Edit, Write, Read, NotebookEdit

- **Edit** replaces `old_string` with `new_string` exactly, and the match must be unique unless `replace_all: true`. Claude Opus 4.6, Claude Haiku 4.5 and older models must read the file first; newer models can edit an unread file when reading it wouldn't prompt. A file changed on disk is still editable when `old_string` matches its current content unambiguously.
- Viewing a single file with `cat`, `nl`, `bat`, `batcat`, `head`, `tail`, `sed -n 'X,Yp'`, `grep`, `egrep`, `fgrep` or `rg` (no pipes or redirects) satisfies read-before-edit without changing permissions.
- **Write** overwrites the whole file. Existing files follow the same read rules as Edit, except notebooks and partially read files, which always need a read.
- Edit, Write and NotebookEdit refuse to change a file that isn't valid UTF-8 and lacks a little-endian UTF-16 byte-order mark, such as Windows-1252 or Shift-JIS text and binary files. Claude is told to use a shell command that keeps the encoding or ask you about converting; deleting the file and recreating it with Write saves UTF-8 and loses the original encoding.
- **Read** returns numbered lines from an absolute path, and doesn't list directories. Oversized whole-file reads return a first page with a `PARTIAL view` notice; `offset` and `limit` fetch more, and `allow_large` reads a text file past the usual size limits in one call when the context has room. Images are resized to model limits. PDFs over 10 pages are read in `pages` ranges of up to 20. Notebooks return cells with outputs; one over 256 KB or the token limit returns an error, and from v2.1.346 Claude can then read a range of cells with `offset` and `limit`. Files over 100 MB are refused.
- **NotebookEdit** targets one cell by `cell_id` in `replace` (default), `insert` (needs `cell_type`) or `delete` mode, under `Edit(...)` rules. Replacing a code cell clears its execution count and saved outputs.
- Read refuses files with binary extensions such as `.xlsx`, `.parquet`, `.heic` or `.zip`; Claude gets a suggested skill or shell route instead, and an `@`-mentioned refused file arrives as a path only.

## Glob and Grep

On macOS, Linux and WSL both are left out by default; Claude searches with `find` and `grep` through Bash, which run embedded `bfs` and `ugrep`. Get them back by naming them in `--tools` or `--allowedTools`, by removing Bash (a deny rule, `--disallowedTools` or `--restricted`), in a subagent that lists them without Bash, or in Code Mode, where code can call both by default (check them with `Grep|Glob` hooks or rules, see Code Mode below).

- **Glob:** `**` recursion, results sorted by modification time and capped (a truncation flag tells Claude to narrow the pattern), including gitignored files unless `CLAUDE_CODE_GLOB_NO_IGNORE=false`.
- **Grep:** ripgrep regex syntax (escape metacharacters, e.g. `interface\{\}`). Modes are `files_with_matches` (default), `content` and `count`; filter with `glob` or `type`; `multiline: true` spans lines, and it respects `.gitignore`.

## WebFetch and WebSearch

- **WebFetch** converts HTML to Markdown and runs your prompt over the page with a small, fast model, so results are lossy. HTTP is upgraded to HTTPS. Responses are cached 15 minutes (`CLAUDE_CODE_WEBFETCH_CACHE_TTL_MS`), downloads fail after five minutes (`CLAUDE_CODE_WEBFETCH_DEADLINE_MS`) or after a stretch with no data (`CLAUDE_CODE_WEBFETCH_SILENCE_MS`, v2.1.333+, default 30 seconds from v2.1.336; `0` turns it off, though a fetch can still time out after 60 seconds with no data), a cross-host redirect is returned to Claude instead of followed, and `localhost` or any dotless hostname is refused in favor of `curl` through Bash.
- On v2.1.290+ WebFetch says how much of a page past 100,000 characters went unread, so Claude can fetch the next part. `CLAUDE_CODE_DISABLE_WEB_FETCH` turns the tool off.
- In auto mode no prompt appears before a fetch except for a domain an `ask` rule matches; the classifier reviews it instead. In Manual and `acceptEdits` modes WebFetch prompts, except for domains your rules decide and a built-in set of documentation domains. **Yes, and don't ask again** saves a `WebFetch(domain:...)` rule to `.claude/settings.local.json`. Sandboxed commands don't inherit the preapproved domains.
- **web-fetch subagent:** signed in with a claude.ai account on v2.1.287+, Claude passes the URL and a question to the built-in `web-fetch` subagent, which reads the page (up to about 48,000 characters in full) and returns an answer. It runs on the `haiku` alias model by default, and your `WebFetch` rules and `PreToolUse`/`PostToolUse` hooks that match `WebFetch` still apply. It is off behind an LLM gateway on v2.1.330+, when feature-flag fetching is off, or with the deny rule `Agent(web-fetch)`.
- **WebSearch** makes up to eight backend searches per call and accepts `allowed_domains` or `blocked_domains` (not both). A non-interactive session allows 200 searches across all subagents (`CLAUDE_CODE_MAX_WEB_SEARCHES_PER_SESSION`); `/clear` resets the count unless work that can still spawn subagents, such as a running workflow, survives it. An interactive session's budget refills over time instead, at 100 calls an hour (`CLAUDE_CODE_WEB_SEARCH_REFILLS_PER_HOUR`; `0` turns refilling off). It is unavailable on Amazon Bedrock and needs an Anthropic-hosted deployment on Foundry.

## Agent

A subagent works in its own context and returns its result; the parent never sees its intermediate calls. If the definition sets neither `tools` nor `disallowedTools`, it inherits every tool available to subagents; with `tools` only it gets the listed tools (plus Read, Write and Edit when `memory` is on); with both set, `disallowedTools` wins. Launching doesn't prompt, but each tool call is checked. Background subagents raise their prompts in your main session, and `Esc` denies just that call. Details are on [[subagents]].

## Monitor and PowerShell

- **Monitor** runs a script in the background and delivers each output line as an event, or opens a `ws://`/`wss://` WebSocket via a `ws` input (`url`, `protocols`). Every watch has a deadline: 5 minutes by default, 30 at most, 10 in single-prompt `-p` runs. It uses Bash permission rules, denies private, link-local and cloud-metadata addresses, and is off when `DISABLE_TELEMETRY` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` is set.
- **PowerShell** is enabled automatically on Windows without Git Bash and on by default for claude.ai and Console accounts with Git Bash. It is opt-in on Linux, macOS and WSL (`CLAUDE_CODE_USE_POWERSHELL_TOOL=1`, PowerShell 7 `pwsh` on `PATH`). It runs with `-ExecutionPolicy Bypass` at process scope unless `CLAUDE_CODE_POWERSHELL_RESPECT_EXECUTION_POLICY=1`. On Windows a `cmd.exe` launcher lets a backgrounded command carry over to the session's next process; `CLAUDE_CODE_DISABLE_WINDOWS_SHELL_LAUNCHER=1` starts commands directly, so they stop when the process exits. Profiles aren't loaded and Windows sandboxing isn't supported. Hooks that inspect shell commands should match `Bash|PowerShell`. On Windows with Git Bash, denying Bash, even a scoped rule such as `Bash(git push *)`, turns PowerShell off for the session because a `Bash` rule doesn't restrict it; add a scoped `PowerShell(...)` deny rule to keep it.

## Code Mode

Experimental and off by default ([[environment-variables]] lists `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE`): instead of requesting tool calls such as `Bash`, `Read` or `Edit` one at a time, Claude writes JavaScript that makes several tool calls in one step, and Claude Code runs it in your session. One piece of code can run commands in parallel, feed one result into the next call and return only the part of the output Claude needs. The conversation shows the tool calls, such as an edit's diff; `Ctrl+O` opens the transcript viewer, where each piece of code is a collapsed **Code** row. It may change or be removed in any release; `/feedback` sends feedback.

- **Turn on:** set `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1` in the shell or in the user-settings `env` block (project settings files ignore it), then confirm **Yes, turn on Code Mode** at the first-session prompt. A line containing `is on` near the top of the session means Code Mode is on; a line saying it will be on after you quit and start again means this session uses the ordinary tools, so exit and restart the same way. Remove the variable or set `0` in the shell, user settings or any `--settings` file to turn it off; `0` in managed settings blocks it for the organization, which can't enable it for users.
- **Requires:** v2.1.323 or later on either release channel; a Claude subscription, a Console account, or a cloud provider (Amazon Bedrock, Google Cloud's Agent Platform, Microsoft Foundry) on v2.1.331+, but not a gateway or Claude for Government; an organization without the HIPAA configuration or zero data retention; Opus 5.5, Sonnet 5.5, Haiku 5.5 or Fable 5.2 (a deployment name or inference profile must point to one); an interactive terminal session on the native build, so not the VS Code panel, the Desktop app or cloud sessions; Git for Windows on Windows. Later minimums: agent teams v2.1.326 (teammates use Code Mode only in the in-process display mode), mods that hook tool calls v2.1.327, feature-flag fetching off or OpenTelemetry events and metrics on v2.1.329, OpenTelemetry tracing on v2.1.333. It also won't start with an API key helper on a direct Anthropic connection. A line starting `Code Mode (experimental) isn't available` near the top of the session, and `/status`, give the reason; common fixes are removing `apiKeyHelper` or `ANTHROPIC_AUTH_TOKEN`, passing a full model name such as `--model claude-opus-5-5` instead of an alias, updating Claude Code or unsetting `CLAUDE_CODE_ENHANCED_TELEMETRY_BETA`, `ENABLE_ENHANCED_TELEMETRY_BETA` or `ENABLE_BETA_TRACING_DETAILED`, and starting without `--restricted`.
- **Subagents:** a subagent with a `tools` list needs `REPL` in it to use Code Mode.
- **File waits:** Code Mode waits up to 5 minutes to read or edit a file.
- **Limits:** a Code Mode session resumed with Code Mode off usually moves to the ordinary tools for good, so keep `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=1` set for `claude --continue` or `claude --resume` to stay in Code Mode; it can't be resumed on a cloud provider after it ran with a subscription or Console account; no file transfers to a connector; no Claude in Chrome or computer use; the session can't move to the Desktop app. Remote Control, `/background` and `/fork` work in Code Mode from v2.1.339.

- **Permissions:** the tool that runs the code is `REPL`. In auto and `bypassPermissions` modes code can run start to finish without a prompt, apart from actions no mode auto-approves. Write `deny` and `ask` rules and `PreToolUse` hooks under each tool's usual name (`Bash`, an MCP tool name); a shell hook should check each part of a compound command, since `git push` in `app` can arrive as `cd 'app' && git push`. In auto mode the classifier reviews the code once before it runs, not each call, and can't see values computed at run time; other modes prompt per call. An `ask` rule on `REPL` shows a prompt without the code (`Ctrl+O` expands the **Code** row). Answering **No** without a comment stops the code; with a comment, only that call is refused. To check the code, match `REPL` in a `PreToolUse` hook and read `tool_input.code`; to check or redact output, use a `PostToolUse` hook on `REPL` and return `updatedToolOutput`. Sandbox settings cover shell commands in the code, not the JavaScript or its file, web and MCP calls. If you check file searches with `Bash` rules or hooks, cover `Grep` and `Glob` too: use the matcher `Grep|Glob` and read `pattern` and `path`, add both tools to `ask` or `deny` rules, and for a path restriction write a `Read` deny rule such as `Read(./secrets/**)` because `Grep` and `Glob` path rules never match.
- **Managed policy:** put `CLAUDE_CODE_EXPERIMENTAL_CODE_MODE=0` in the `env` block of each existing policy source (MDM or managed settings file, server-managed settings, and each `managedSettings` object a policy helper outputs). Adding it to a new higher-ranked source makes Claude Code ignore the existing policy's permission rules and most other settings by default. A user who sets a provider variable such as `CLAUDE_CODE_USE_BEDROCK` can start Code Mode without receiving server-managed settings, so deploy the variable through MDM or a managed file for those users.
- **Long-running code:** while waiting, code stops after ten minutes; in Manual and `acceptEdits` modes, time at a tool's permission prompt doesn't count (v2.1.328+). In background mode (start in auto or `bypassPermissions`; not with tool names in `--tools`) you can keep talking and code runs up to two hours; recover with `claude --continue --permission-mode auto`. `Esc` stops code in progress; stop background code from `/tasks`.
- **Hooks:** a `PreToolUse` hook that times out or doesn't finish refuses the call (`the hook did not finish`); on v2.1.329+ any other failure goes on to permission checks unless the `command` or `http` hook sets `"onFailure": "block"`, and `"onFailure": "continue"` also lets a timeout through. From v2.1.328 `UserPromptSubmit` hooks no longer receive code output; before that, don't block when `source` is `poll_event`. Permission prompts with a countdown appear in auto mode after you approve code yourself following repeated classifier blocks, or after an `ask` rule or hook on `REPL`; an unanswered call is refused.
- **OpenTelemetry:** `tool_decision` and `tool_result` events for calls made by the code use each tool's usual name, with `tool_use_id` values starting `repl_` or `toolu_cc_`. In auto mode a call the classifier's code review covers has no `classifier_verdict`; look on the `REPL` call's `tool_decision` events with that `request_id`. On v2.1.333+ with tracing on, calls from code appear under the `claude_code.tool.execution` span of the `REPL` call. Spans can be lost when Claude Code exits right away or the collector falls behind, so audit from events too. Leave `OTEL_LOG_TOOL_CONTENT` unset if the backend shouldn't receive what those calls return, and then also leave `OTEL_LOG_TOOL_DETAILS`, `OTEL_LOG_RAW_API_BODIES`, `OTEL_LOG_ASSISTANT_RESPONSES` and `OTEL_LOG_USER_PROMPTS` unset.

## Availability notes

- **Task tools** (`TaskCreate`, `TaskGet`, `TaskUpdate`, `TaskList`, `TodoWrite`) are provided by default only on Claude 3.x, Opus 4 through 4.7, Sonnet 4 through 4.6 and Haiku 4.5. On other models, opt in with `CLAUDE_CODE_ENABLE_TODO_TOOLS=1` or by naming a task tool in `--allowedTools` or `--tools`. Background and cloud sessions provide them on every model.
- **EndConversation** appears only in interactive terminal sessions on Opus 4.8, Sonnet 5, Fable 5 or later, never in `-p`, the SDK, the VS Code panel, GitHub Actions, cloud sessions, bare mode or third-party providers. Deny rules can't remove it while other tools remain; an ended session accepts only `/clear`, `/resume`, `/help`, `/exit` and `/feedback`.
- **LSP** stays inactive until a code intelligence plugin and its server binary are installed, and never runs in cloud sessions.
- **SendFeedback** drafts are saved under `~/.claude/feedback/drafts/` and sent only from `/feedback`. Turn drafting off with `feedbackDrafts` or `CLAUDE_CODE_SEND_FEEDBACK=0`.
