---
title: Permissions and Modes
type: reference
tldr: "Permission modes, rules, auto mode, trust"
sources:
  - raw/docs/changelog-2.1.339-to-2.1.341.md
  - raw/docs/official/permission-modes.md
  - raw/docs/official/permissions.md
  - raw/docs/official/auto-mode-config.md
  - raw/docs/official/auto-mode-classifier-billing.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/official/env-vars.md
related: ["[[sandboxing-and-security]]", "[[settings]]", "[[hooks]]", "[[headless-mode]]", "[[enterprise-admin]]", "[[trustworthy-agents]]"]
created: 2026-09-15
updated: 2026-12-10
confidence: high
last_verified: 2026-12-10
aliases: [permission-modes, auto-mode, allow-ask-deny-rules, bypass-permissions, plan-mode]
---

# Permissions and Modes

A **permission mode** sets the session baseline and **permission rules** (allow, ask, deny) pre-approve or block specific tools. Claude Code enforces both; a prompt or CLAUDE.md shapes only what Claude tries. The OS-level sandbox is in [[sandboxing-and-security]].

## The six modes

| Mode (config value) | Runs without asking | Use for |
|:--|:--|:--|
| `default` (labeled **Manual**; `manual` alias) | File reads inside the working directories and other actions that need no approval, such as starting a subagent | Sensitive work, unfamiliar code |
| `acceptEdits` | Reads, file edits, and `mkdir`, `touch`, `rm`, `rmdir`, `cp`, `sed` inside the working directories; `mv` always asks, so headless, background and scheduled runs in this mode need an allow rule such as `Bash(mv *)` | Iterating while you review diffs afterwards |
| `plan` | Reads and exploration; edits blocked until you approve a plan | Exploring before changing code |
| `auto` | Everything, with a classifier reviewing actions | Long tasks, less prompt fatigue |
| `dontAsk` | Reads and pre-approved tools; anything that would prompt is denied | Locked-down CI and scripts |
| `bypassPermissions` | Everything | Isolated containers and VMs only |

Never auto-approved in any mode, `bypassPermissions` included: tools matched by an explicit ask rule, `AskUserQuestion` and MCP tools marked `requiresUserInteraction`, connector tools an organization set to `ask`, the first file transfer from your computer to each supporting connector other than Google Drive, Gmail and Microsoft 365 (an allow rule or a classifier allow doesn't skip it), PowerShell commands flagged `could not fully check your permission rules` (approve the prompt if you trust the command; if denied, ask Claude to reword it), `rm`/`rmdir` targeting a critical path, and, while `permissions.blockReadsOutsideWorkingDirectories` is on, unsandboxed reads outside the working directories or commands the shell parser can't trace. Deny rules block in every mode. While `permissions.blockWritesOutsideWorkingDirectories` is on (v2.1.314 or later), Write, Edit and NotebookEdit refuse paths outside the working directories in every mode; it doesn't limit shell commands, so use sandboxing for those. Allow rules have no effect in `bypassPermissions`.

### Which mode a session starts in

A terminal session takes the first of these that applies:

1. `--permission-mode <mode>` or `--dangerously-skip-permissions`
2. `permissions.defaultMode` in a settings file. `"auto"` and `"bypassPermissions"` don't take effect from a project's `.claude/settings.json` or `.claude/settings.local.json`; put them in `~/.claude/settings.json`, `--settings`, or managed settings.
3. The built-in default: `auto` in an interactive terminal or the VS Code extension on every plan and provider (v2.1.283 or later). Other cases start in `default` (Manual): `claude -p` and Agent SDK runs with no mode set (v2.1.302 or later), any session when `disableAutoMode` is `"disable"`, and a session in an organization with the HIPAA configuration on v2.1.285 through v2.1.325 (from v2.1.326 those sessions start in auto; to keep starting in Manual, set `permissions.defaultMode`). Pass `--permission-mode auto` to start a `-p` run in auto mode. In a `-p` or SDK run, calls needing approval are denied unless an allow rule, hook, `canUseTool` callback or permission prompt tool approves them.

If `auto` is selected but unavailable, the session starts in Manual.

### Switching during a session

On a direct Anthropic connection, switching to auto mode during a reply means fewer of that reply's remaining edits and commands ask for approval.

- **CLI and JetBrains:** `Shift+Tab` cycles `default` → `acceptEdits` → `plan`, then `auto` if enabled (from `auto` the first press goes to `default`), and `bypassPermissions` only when you launched with `--dangerously-skip-permissions`, `--allow-dangerously-skip-permissions` or that mode. `dontAsk` never joins the cycle. Where auto mode is available, Bash prompts offer **Yes, and switch to auto mode**.
- **VS Code and Desktop:** the mode indicator or selector ([[ide-integrations]], [[desktop-app]]).
- **Cloud sessions** ([[claude-code-on-the-web]]) offer Accept edits, Plan, and Auto, and ignore `dontAsk` and `bypassPermissions` from settings files.

## Plan mode

Claude explores and writes a plan without editing source. Enter it with `Shift+Tab`, `/plan` on a single prompt, or `claude --permission-mode plan`. With auto mode available and `useAutoModeDuringPlan` on (the default), the classifier reviews shell commands while planning; otherwise commands outside the read-only set prompt.

When the plan is ready, choose **Yes, and use auto mode** (**Yes, auto-accept edits** when auto isn't available to the session), **Yes, manually approve edits**, or **No, keep planning**; `Ctrl+G` edits the plan first. Typing while **Yes** is selected sends your words to Claude as feedback.

## Auto mode

A classifier reviews each action before it runs, blocking actions that escalate beyond your request, target unrecognized infrastructure, or look driven by hostile content. It reduces prompts but doesn't guarantee safety.

**Requirements.** On the Anthropic API, Claude Platform on AWS and Claude Models on Google Cloud it needs Opus 4.6 or later, Sonnet 4.6 or later, Haiku 5.5, or a Fable model; on Bedrock, Agent Platform, Foundry and signed-in apps-gateway sessions it needs Sonnet 5 or later, Opus 4.7 or later, Haiku 5.5 (v2.1.293 or later), or a Fable model. Older models are unsupported, and on an unsupported model the session starts in Manual. Team and Enterprise admins turn it off with `permissions.disableAutoMode: "disable"` in managed settings; it also applies to running sessions, soon after they next enter auto mode.

**Classifier model.** Requests go to Claude Sonnet 5 by default (Sonnet 4.6 if the session runs on it; `ANTHROPIC_DEFAULT_SONNET_MODEL` if set). If that model is unavailable or excluded by the organization's model policy, the session's model is used, or an Opus model in a Fable session. From v2.1.302, `CLAUDE_CODE_AUTO_MODE_MODEL` set to a full model ID picks another model; if your provider can't serve it, every checked action is denied. Check what ran with `claude --permission-mode auto --debug-file classifier-debug.log` and search for `classifier request started`.

**Decision order** (first match wins):

1. Allow, ask, and deny rules resolve immediately, except: protected-path writes, critical-path removals, and commands carrying per-command sandbox domains go to the classifier; `requiresUserInteraction` MCP tools and content-scoped ask rules such as `Bash(git push *)` prompt. Browser and simulator actions from MCP servers, such as Playwright clicks, are blocked when the safety check flags them, even if a rule allows them.
2. Reads and working-directory edits are auto-approved, except protected paths. Reads outside the working directories run without a question; `permissions.blockReadsOutsideWorkingDirectories` still blocks them.
3. Everything else goes to the classifier. Claude Code's own classifier requests include user messages, CLAUDE.md, and tool calls other than some read-only lookups such as file reads. Outside Code Mode it also reviews each `SendMessage` to another agent before delivery (v2.1.222 or later); an allow rule matching `SendMessage` or a `PreToolUse` `"allow"` can skip that review.
4. On a block, Claude gets the name of the matched policy or rule, such as `[Destructive or Unwanted Actions]` or `[Data Exfiltration]`, and tries another approach. Claude is told to stop only the programs it started, unless you ask it to stop another.

**Blocked by default** (abridged; `claude auto-mode defaults` prints the rules built into Claude Code, though the server's built-in rules can differ while `/status` shows `Auto mode server` as `Enabled`): `curl | bash`, sending sensitive data out, production deploys, mass cloud deletion, IAM or repo permission grants, force push, `git reset --hard`, `terraform destroy`. **Allowed by default:** working-directory file operations, installing declared dependencies, sending `.env` credentials to their matching API, read-only HTTP, and pushing to any branch of the working repo, the default branch included, except branches named as deploy targets such as `production` or `gh-pages`, which the classifier judges on their own terms. The classifier also blocks recursive forced deletes whose target is an unassigned shell variable until you name the exact path.

In auto mode, broad allow rules that grant arbitrary code execution are dropped until you leave it: `Bash(*)`, `PowerShell(*)`, wildcarded interpreters like `Bash(python*)`, a wrapper followed only by a wildcard (`Bash(timeout *)`), shell rules starting with a wildcard (`Bash(* --version)`), some wildcarded paths (`Bash($HOME/bin/*)`), package-manager run commands, and `Agent` and `Monitor` allow rules. Narrow rules such as `Bash(npm test)` stay in effect. `autoMode.classifyAllShell: true` suspends every shell allow rule, in plan mode too while the classifier reviews commands.

**Fallback.** After 3 consecutive blocks or 20 in a session (not configurable), auto mode pauses and prompting resumes. In terminal sessions with the countdown, the third block in a row shows `Claude Code will automatically block this request` and you have two minutes to answer; the Up or Down arrow key keeps the prompt waiting, and on timeout the action is blocked and Claude keeps working (outside Code Mode the next prompt in that run of blocks waits until you answer). Blocks count as in a row even when Claude reads files or runs an allowed command between them. The **Recently blocked** tab in `/permissions` lists blocks; `r` approves an action so Claude may retry it (it is checked again and can be blocked again). Use a deny rule, not a chat instruction, for a hard boundary.

**Subagents** started with the Agent tool are checked at spawn, on every action, and on return (not agent-team teammates, on return); a flagged or unreviewable report still arrives, prefixed with a warning. A subagent's `permissionMode` frontmatter is ignored.

**Approvals in chat** clear a block only if you name the action and what makes it dangerous ("force-push to `release`", not "you can force-push"), and cover that one action; use `autoMode.allow` for standing patterns.

**Server-side review.** Where it applies, the server checks classifier-bound actions inside the session's own model requests, so there are no separate classifier calls to bill. It applies on direct Anthropic API connections (interactive terminal v2.1.271 or later on Pro, Max, Ultra and Team, v2.1.278 or later on Enterprise and API accounts; `-p` and VS Code v2.1.278; Agent SDK and desktop v2.1.281; any session that doesn't fetch feature flags from v2.1.282), on cloud providers and `ANTHROPIC_BASE_URL` gateways (v2.1.278), in signed-in Claude apps gateway sessions (v2.1.280) and in Anthropic-hosted cloud sessions. File edits, read-only shell commands and sandboxed shell commands then also wait for review. If the server doesn't review the session, Claude Code falls back to its own classifier requests; an action the server gives no verdict for is denied, and ten in a row stop the turn. A hook or mod that changes an action's input after the server's review can cause that denial ([[hooks]]). From v2.1.339, when the safety check can't run, auto mode asks you in more cases instead of refusing: about actions, and about new hosts that sandboxed commands try to reach. `CLAUDE_CODE_AUTO_MODE_SERVER=0` forces Claude Code's own classifier (on a direct API connection it needs v2.1.281 or later) and `1` turns server review on in a session without it; `CLAUDE_CODE_DISABLE_EXPERIMENTAL_BETAS=1` also stops Claude Code asking while `CLAUDE_CODE_AUTO_MODE_SERVER` is unset. `/status` shows an **Auto mode server** row: `Enabled` while the server's checks decide actions, `Disabled` once the session has fallen back.

**Built-in check ending.** From v2.1.339, a session that connects to Anthropic directly or through a gateway and doesn't get the server-side check shows a warning that auto mode's built-in safety check is ending and that the server-side check replaces it. Sessions that connect directly or through a gateway also show a warning about what will change for hooks that edit tool input after the built-in check ends ([[hooks]]).

**Classifier request charges.** On Pro, Max, Ultra and Team plans the notice below never appears. Elsewhere, when the server's checks aren't reaching the session (most often an LLM gateway or proxy that strips headers, drops unknown request fields or edits responses, or a platform or region the server checks haven't reached), Claude Code shows `We're changing auto mode to no longer charge for classifier requests in Claude Code. However, this session isn't eligible.` and holds the first action it would check until you answer:

- **Enter** continues. The session uses Claude Code's own classifier requests, billed as token usage ([[costs-and-usage]]), and the notice doesn't return that session. When it named a gateway, the acknowledgment lasts 24 hours on this machine; otherwise it returns the next time a session falls back.
- **Esc** or **Ctrl+C** cancels: the action doesn't run, the turn stops, the session stays in auto mode and nothing is remembered. `Shift+Tab` leaves auto mode.
- Where nothing can wait for an answer, the same text goes to stderr in `-p` mode and to a `system` warning message in `stream-json` output, and the session continues.

To make a gateway eligible, it must forward both the `anthropic-beta` header and the `safeguards` body field unchanged (on the Bedrock InvokeModel format, the `anthropic_beta` body field instead), and return responses and streaming events without dropping fields or rewriting tool-use IDs, keeping `safeguard_results`. If the gateway can't, set `CLAUDE_CODE_AUTO_MODE_SERVER=0` (shell or `env` setting) so classifier requests are always Claude Code's own and the notice doesn't appear; the variable is temporary and may be removed. Gateway details: [[llm-gateways]].

**Trusted infrastructure.** By default the classifier trusts only the working directory and the repo's configured remotes. Add your org's repos, buckets, and domains to `autoMode.environment` in user, managed or `--settings` settings (project settings are ignored); `/auto-mode-setup` drafts entries. The `/permissions` **Auto mode** tab (v2.1.246 or later, CLI only) edits the rules and environment entries without opening a settings file. In each of `autoMode.allow`, `soft_deny` and `hard_deny` that you set, include the literal string `"$defaults"` to keep the built-in rules. `claude auto-mode config` shows the rules in use, `claude auto-mode critique` reviews custom ones, and `claude auto-mode reset` resets them.

## dontAsk and bypassPermissions

`dontAsk` denies every call that would prompt, including ask rules and `AskUserQuestion` (an installed mod can still approve some calls, and `dontAsk` doesn't stop a tool call a mod makes itself), which suits CI. To deny prompting calls while staying in another mode, set `permissions.denyInsteadOfPrompting` to `true` in user or managed settings:

```bash
claude -p "run the test suite" --permission-mode dontAsk --allowedTools "Bash(npm test)" "Read"
```

`bypassPermissions` (`--dangerously-skip-permissions`) skips prompts and safety checks and offers no protection against prompt injection.

- It can't be entered from a session started without it.
- On Linux and macOS it refuses to run as root or under `sudo` outside a recognized sandbox.
- `--restricted` refuses it, and admins can block it with `permissions.disableBypassPermissionsMode: "disable"`.
- The first interactive start shows a warning dialog; accepting sets `skipDangerousModePermissionPrompt` to `true` in `~/.claude/settings.json`. A background session honors an acceptance recorded in user or managed settings only; otherwise `claude --bg --permission-mode bypassPermissions` is refused or ignored.

Run it only inside a container, VM, or sandbox runtime (see [[sandboxing-and-security]]).

## Protected and critical paths

**Protected paths:** writes prompt in `default` and `acceptEdits`, go to the classifier in `auto`, are denied in `dontAsk`, and are allowed only in `bypassPermissions`. An allow rule such as `Edit(.claude/**)` doesn't pre-approve them. The directories are `.git`, `.config/git`, `.vscode`, `.idea`, `.husky`, `.cargo`, `.devcontainer`, `.yarn`, `.mvn`, and `.claude` except `.claude/worktrees`; the files include shell rc files (`.bashrc`, `.zshrc`, `.profile`, `.envrc`), `.gitconfig`, `.gitmodules`, `.npmrc`, `.pre-commit-config.yaml`, `.mcp.json`, and `.claude.json`.

**Critical paths:** no allow rule or `PreToolUse` hook can approve `rm` or `rmdir` against the filesystem root, a top-level directory, your home directory, the working directory or its parents, or a glob or trailing slash directly under a shell variable, such as `rm -rf "$DIR"/*`, which removes from root if the variable is empty. Such a removal (even nested in a subshell or substitution) is asked in most modes, sent to the classifier in `auto` and denied in `dontAsk`; guarding every expansion (`"${DIR:?}"`) or a literal path makes it non-critical. A recursive `rm` whose target is only command-substitution output, such as `rm -rf "$(pwd)"`, asks even with an allow rule and in auto and bypass mode (`CLAUDE_CODE_DISABLE_SUBSTITUTION_RM_PROMPT=1` turns that off). In auto and bypass mode this prompt denies after 2 minutes (`CLAUDE_CODE_DISABLE_DANGEROUS_RM_TIMEOUT=1` removes the timeout).

**Symlinks:** writes are judged by where they land.

## Rule syntax

A rule is `Tool` or `Tool(specifier)`, evaluated **deny, then ask, then allow**; the first match wins and specificity doesn't matter, so `Bash(aws *)` in deny beats `Bash(aws s3 ls)` in allow. A deny rule naming a bare tool (`Bash`) removes it from Claude's context. In `/permissions`, **Yes, and don't ask again** saves Bash and WebFetch approvals to `.claude/settings.local.json`; file-edit approvals last only for the session.

| Rule | Matches |
|:--|:--|
| `Bash(npm run *)` | `npm run build`, `npm run` (a trailing ` *` also matches the bare command) |
| `Bash(ls *)` vs `Bash(ls*)` | The space matters: only the second also matches `lsof` |
| `Read(./.env)`, `Read(**/.env)` | That file; any `.env` at or below the current directory |
| `Edit(/src/**)` | `src/` relative to the settings source (`//path` absolute, `~/path` home) |
| `WebFetch(domain:*.example.com)` | Subdomains at any depth, not `example.com` itself |
| `mcp__github__get_*` | One server's tools; allow globs need a literal `mcp__<server>__` prefix |
| `Agent(Explore)`, `Agent(model:opus)` | That subagent; and, in deny or ask only, calls whose top-level `model` is `opus` |

Bash matching details:

- **Compound commands** split on `&&`, `||`, `;`, `|`, and newlines; every part must match.
- **Wrappers** such as `timeout`, `nice`, `nohup`, and bare `xargs` are stripped before matching. Runners such as `npx` and `devbox run` are not, so write `Bash(devbox run npm test)`.
- **Rules match command text:** `Bash(git push *)` doesn't stop `git -C . push`.
- **Read-only commands** (`ls`, `cat`, `grep`, `find`, read-only `git`) never prompt. The set isn't configurable; add an ask or deny rule to gate one.
- **Path rules** only apply to `Edit(...)` and `Read(...)`. `Write(...)` path rules are never consulted.

## Precedence, hooks, and managed policy

Rules follow normal [[settings]] precedence, but a deny at any level can't be overridden. A managed deny beats `--allowedTools`, and a user-level deny beats a project-level allow. `allowManagedPermissionRulesOnly` makes managed settings the only rule source, and then repository, user and `--add-dir` skills and commands can't pre-approve their tools with `allowed-tools` (see [[enterprise-admin]]). `PreToolUse` hooks run before the prompt and can allow, ask, or deny, but deny and ask rules still apply after a hook returns `"allow"`. A hook exiting with code 2 blocks before rules are evaluated. See [[hooks]].

## Working directories

Claude reads files in the launch directory without prompting. Extend that with `--add-dir <path>`, `/add-dir`, or `permissions.additionalDirectories`, or move the session with `/cd <path>` ([[slash-commands]]), which loads the new directory's project config after a trust prompt. Added directories grant file access, not configuration, and only `--add-dir` and `/add-dir` also load that directory's skills, commands and subagents.

Project `permissions.allow` rules and `additionalDirectories` apply only after you accept the workspace trust dialog, keyed on the git repository root; deny and ask rules apply immediately. `claude -p` and SDK runs have no dialog: project allow rules are skipped with a warning, but project hooks, the `env` block, `apiKeyHelper` and `.mcp.json` servers still run. To trust a folder by hand, set `projects["<path>"].hasTrustDialogAccepted` to `true` in `~/.claude.json` (use `/` in Windows paths). Demo mode (`IS_DEMO`) and background sessions ask for folder trust too, and Claude asks before using a worktree of another repository, such as a submodule, that you haven't trusted.

Before `claude -p` in a repository you didn't write, pass `--setting-sources user` or `--bare`, plus `--settings '{"disableAllHooks": true}'` ([[headless-mode]]). The classifier's rationale: [[trustworthy-agents]].
