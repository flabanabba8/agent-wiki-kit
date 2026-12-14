---
title: Cloud Sessions, Remote Control and Mobile
type: reference
tldr: "Cloud sessions, teleport, Remote Control, mobile"
sources:
  - raw/docs/official/self-hosted-environments.md
  - raw/docs/official/self-hosted-environments-reference.md
  - raw/docs/official/claude-code-on-the-web.md
  - raw/docs/official/web-quickstart.md
  - raw/docs/official/cloud-environments.md
  - raw/docs/official/remote-control.md
  - raw/docs/official/mobile.md
  - raw/docs/official/commands.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[desktop-app]]", "[[ci-cd-and-code-review]]", "[[slack-and-claude-tag]]", "[[routines-and-scheduling]]", "[[hooks]]", "[[channels]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
valid_until: 2027-03-15
aliases: [cloud-sessions, cloud-session, claude-code-on-the-web, claude-teleport, remote-control, claude-code-mobile, cloud-environments]
---

# Cloud Sessions, Remote Control and Mobile

A cloud session is a Claude Code session running on cloud infrastructure instead of your machine; Remote Control steers a local session from elsewhere.

| | Cloud session | Local session with Remote Control |
|---|---|---|
| Code runs on | Cloud VM, Anthropic-managed by default | Your machine |
| Start it from | claude.ai/code ("Claude Code on the web"), the mobile Code tab, a Desktop environment under **Cloud**, `claude --cloud`, cloud scheduled tasks | Your terminal, the VS Code extension, or the Desktop app |
| You chat from | claude.ai, the mobile app, or Desktop | claude.ai or the mobile app, plus where you started it |
| Uses your local config | No, only what's in the repo | Yes |
| Requires GitHub | Yes, or a local repo bundled with `--cloud` | No |
| Keeps running if you disconnect | Yes | While the session stays open on your machine |
| Permission modes | Accept edits, Plan, Auto | Manual, Accept edits, Plan, Auto (from claude.ai and mobile) |
| Network | Configurable per environment | Your machine's network |

Both require a claude.ai account; neither works with a Console API key or a Console sign-in, or through Bedrock, Agent Platform or Foundry. Chat events into a local session: [[channels]]. Scheduled cloud runs: [[routines-and-scheduling]]. For Claude to start and track many cloud sessions for one body of work, see [[claude-projects]].

## Cloud sessions

Available on Pro, Max, Ultra and Team plans, and for Enterprise users with a seat that includes Claude Code. Zero Data Retention, HIPAA-configured and customer-managed-key organizations can't use it. Where custom roles govern access you also need a role with the cloud sessions permission (Organization settings > Roles). Sessions count toward your plan's usage limits, with no separate charge for the VM.

### Connect GitHub

- **Claude GitHub App**, via browser onboarding at claude.ai/code: all public repos, plus private repos where the App is installed. Also enables PR auto-fix.
- **`/web-setup`** in the CLI: every repo your `gh auth token` can access; sends that token to your Claude account. On Team/Enterprise, an Owner must turn on **Quick setup** (Organization settings > Claude Code) first, which also skips the GitHub App prompt; where an admin disabled cloud sessions it returns `Cloud sessions are disabled by your organization's policy`.
- Project threads need the Claude GitHub App on each repository they clone, whichever method you used.

On Team and Enterprise the Owner also enables the GitHub connector under Admin settings > Connectors. Onboarding can create a **Default** environment with **Limited** network access, unless your organization turned off personal environments; on Team and Enterprise some organizations get it automatically, otherwise a **Create your first cloud environment** form appears and **Create & finish** creates it. GitHub credentials stay encrypted on Anthropic's servers and never enter the VM. Project threads need the Claude GitHub App on every repository they clone.

### How a session runs

1. The repo is cloned into a fresh Ubuntu 24.04 x86_64 VM; the environment's setup script runs.
2. Network access follows the environment's access level.
3. Claude works; watch and steer, or leave it.
4. Claude pushes a branch. The **Changes** card beside the chat shows lines added and removed; open it to see the diff (against the base branch, or any branch via **Compare against**), leave inline comments, then **Create PR** (right-click it to switch to a draft PR). The diff omits changes made by commands Claude ran, and edits after the last push, until Claude commits and pushes. For CI and review-comment watching, use auto-fix ([[ci-cd-and-code-review]]). A running session can attach another repository, even from a different GitHub owner.

Pre-fill a new session with claude.ai/code URL parameters `prompt` (`q`), `prompt_url`, `repositories` (`repo`) and `environment`.

### From terminal to cloud: `--cloud`

```bash
claude --cloud "Fix the authentication bug in src/auth/login.ts"
claude -p "your message" --cloud <session-id>   # queue a follow-up, then exit
```

- `--cloud` clones your GitHub remote at the current branch, not your local checkout, so push first. Each call creates a separate session; several run in parallel. If the terminal prints `Branch <name> is not on GitHub`, the session still starts, but from a pushed commit or the default branch instead of your branch.
- With feature-flag fetching on, Claude Code can bundle the local repo, for example with no git remote or no Claude GitHub App on its github.com repo: full history plus uncommitted changes to tracked files, but not untracked files, under 100 MB. On macOS, Linux and WSL, uncommitted changes to credential-like files (`.env`, `*.tfvars`, `id_rsa`, `*.pem`) and Git LFS-managed files are left out and named in a `Left on this machine:` notice; native Windows uploads tracked changes as they are. The upload needs git 2.31 or later and a supported checkout layout (not a submodule, `--separate-git-dir`, `--shared`, `--reference`, `core.worktree`, reftable or a sparse linked worktree), else it stops with `Not uploading this working tree:`. `CCR_FORCE_BUNDLE=1` always bundles, which also runs GitLab or Bitbucket repos, though results can't be pushed back.
- Follow-ups accept a bare `session_...`/`cse_...` ID or a claude.ai/code URL. `--output-format json` returns `{ok, session_id, url}`. The org's `allow_remote_sessions` policy must be on. Send failures name their cause (third-party provider, policy off or unverifiable, `Session not found: <id>`, archived session); a bare `--cloud <session-id>` without `-p` is refused.

### From cloud to terminal: teleport

`claude --teleport` (a picker), `claude --teleport <session-id>`, or `/teleport` (alias `/tp`) inside a session pulls a cloud session into your terminal. It needs a clean git state (commit, or stash when prompted), the same repository rather than a fork, the branch pushed, and the same account — API-key or Console auth fails with `Unable to get organization UUID` or a "need a claude.ai sign-in" message, so run `claude auth login` (or `/login` in a session).

A compacted cloud session arrives as its summary, not the earlier messages. If `claude --teleport` prints `was not checked out`, stop commands Claude is still running in your checkout and run the git commands it prints. Teleport's branch fetch never prompts: load your key into `ssh-agent` and run `git fetch` once by hand if git or ssh would ask for a passphrase or host confirmation. The terminal gets its own copy; local work doesn't sync back, and `--resume` lists only local history. Desktop's **Continue in cloud** session-menu item sends a local session the other way ([[desktop-app]]).

### Inside a cloud session

- **Commands**: text-output ones such as `/compact`, `/context` and `/clear` (fresh context in the same session) work, and picker commands take an argument, e.g. `/model sonnet`. `/config` opens your claude.ai settings instead of setting a value: change a setting through an environment variable, or commit it to the repo's `.claude/settings.json` in a single-repository session. A message you send while Claude works queues until read; its ✕ takes it back into the message box.
- **Plugin suggestions**: a card with an **Add** button means Claude suggests plugins; Add turns one on for your claude.ai account. Deny the `SearchPlugins` and `SuggestPluginInstall` tools under `permissions.deny` to stop suggestions (ignored where managed settings set `allowManagedPermissionRulesOnly`).
- **Your computer from a cloud session**: on Pro, Max and Ultra, in sessions you start outside a project, Claude can use a folder on your Mac or Linux computer (e.g. run an Xcode build) through Claude Desktop v5.11492.5 or later, which must stay open. In Desktop **Settings > Code** (or **Claude Code**), **Remote Control** group, turn on **Let your phone and claude.ai start sessions here** and **Let cloud sessions run commands here in auto mode** (needed even outside auto mode), and add the folder. Then ask Claude to use your computer and select **Allow**. It uses that folder's files, not the session's cloud copy; commands start in the folder but can reach outside it, so add deny rules to `~/.claude/settings.json` and turn on the sandbox. The session can't be shared and opens only on trusted devices, even after you disconnect (select the computer's label, then **Disconnect**).
- **Subagents**: subagents in `.claude/agents/` work.
- **Compaction**: Haiku 4.5, Sonnet 4.5, Opus 4.5 and earlier, and Sonnet 4.6 or Opus 4.6 with extended context, can reach the context limit before compacting; other models compact automatically before the auto-compact window fills. To compact earlier, set a smaller window, such as `150000`, with `CLAUDE_CODE_AUTO_COMPACT_WINDOW` in the environment variables.
- **Session links**: Claude Code instructs Claude to add a `Claude-Session: <url>` trailer to commits; set `attribution.sessionUrl` to `false` in a settings file the session reads to turn that off; the ID is in `CLAUDE_CODE_REMOTE_SESSION_ID`.
- **Archiving**: it removes a session from the sidebar (find it in the archived sessions list at claude.ai/code to unarchive); deleting is permanent. Auto-fix is a per-PR toggle in the PR's **⋯** menu on the **Changes** card; it is unavailable where PR Steward works on your pull requests.
- **Expiry**: idle sessions stop and their VM is reclaimed; waiting for you to approve or sign in to an MCP connector counts as idle. Reopening restores the conversation, and tracking of MCP tasks still running on a connector, on a fresh VM, losing other running work: subagents, shell commands and session-scoped scheduled tasks or `/loop`s (Claude is told which stopped). Subagents resume on their own after the restart, and you can still answer their permission prompts. A session whose starting branch was deleted reopens on the session's own branch if that was pushed. Commands time out after 2 minutes by default (up to 10; Claude Code can then move one to the background until its background time limit); SessionStart hooks cancel after 600 seconds; raise command limits with `BASH_DEFAULT_TIMEOUT_MS` and `BASH_MAX_TIMEOUT_MS` in the environment variables.

## Cloud environments

An environment is a saved configuration used wherever a cloud session starts: claude.ai/code, `claude --cloud`, Desktop, mobile, routines and Claude Tag. Project threads use the environment in the project's settings. Add or edit one from the environment selector under the message box on the new-session screen at claude.ai/code (the selector disappears after the first message; edit a running session's via the **⋯** menu after its title, then **Edit environment**); environments archive but don't delete (archiving turns off cloud scheduled tasks that use one, may end running sessions' network-secret access, and sends CLI sessions to the fallback environment until `/remote-env` picks another; running sessions continue). `/remote-env` sets the CLI default, saved as `remote.defaultEnvironmentId`.

Access levels: **None** (no outbound traffic), **Limited** (default: package registries, GitHub and cloud SDKs while **Allow package managers** is checked, plus domains you list, one per line, with `*.` for subdomains), or **Full** (any domain). Changing an environment's access reaches its running sessions within about a minute.

Every level still reaches GitHub (via proxy), MCP connectors you enable in your own environments, API-credential hosts and the Anthropic API. In a shared environment set to **None**, or saved at **Limited** with **Allow package managers** cleared, connectors whose hosts aren't listed can be dropped; an Owner selects **Limited** and adds the connector's host to **Allowed domains** to keep one. Other settings:

- **Environment variables**: `.env` format, readable by anyone using the environment, so no secrets. Sessions read them at creation and again whenever the VM is restored or rebuilt (not on every edit); `OTEL_*` variables go only to Claude Code's own telemetry.
- **Network secrets** (Anthropic-hosted environments on every plan, not self-hosted): the agent proxy adds the key for the hosts you list after requests leave the VM, so Claude never sees it; never attached to GitHub, Claude Code's telemetry export, the Anthropic API or setup scripts. On Team and Enterprise an Owner edits shared environments' secrets; people with the Admin or User role get a shorter single-host form on their own environments and ask an Owner for shared ones. Add one from the **Network secrets** row, then **Add secret**; to change one, delete and re-add. Unavailable with customer-managed keys.
- **GitHub proxy**: credentials stay outside the VM, the proxy rejects branch deletions and tag pushes (use GitHub branch protection to limit which branches update), serves API requests only for attached repositories, and rejects GraphQL with a 403, so `gh pr` and `gh issue` fail while `gh api` REST calls and `gh workflow list` work; `GH_TOKEN` and `GITHUB_TOKEN` read as `proxy-injected`.
- **Pre-installed tools**: Chrome for Testing at `/usr/bin/google-chrome` (`CHROME_PATH`), Python, Node.js 22 (default) and 24 (put `/opt/node24/bin` first on `PATH`), Ruby, PHP 8.3, OpenJDK 21, Go, Rust, GCC/Clang, Docker, PostgreSQL 16 and Redis 7.0 (installed, not running), `gh`, `jq` and ripgrep; ask Claude to run `check-tools` for versions.
- **Git providers**: a setting, off by default, lets Team and Enterprise Owners limit which GitHub organizations and personal accounts can be linked to the organization.
- **Resources**: about 4 vCPUs, 16 GB RAM, 30 GB disk; heavier jobs need Remote Control or a self-hosted environment.

### Shared environments

A setup script runs as root in Bash before Claude Code launches, must exit 0 and should finish in about five minutes. The resulting filesystem is snapshotted and reused until the script or allowed hosts change or about two days pass.

To keep personal preferences out of a shared repo, have a setup script on one of your own environments write `~/.claude/CLAUDE.md`. A SessionStart hook lives in the repo, runs after launch on every start and resume, and works locally too. Use setup scripts for toolchains, hooks for project setup ([[hooks]]); to run a hook only in the cloud, exit early unless `CLAUDE_CODE_REMOTE` is `true`.

### What carries over

The fresh clone carries the repo's `CLAUDE.md`, `.claude/rules/`, `.claude/skills/`, `.claude/agents/` and `.claude/commands/`, and your organization's server-managed settings (not in Claude Tag sessions or on a self-hosted runner using Amazon Bedrock or Google Cloud's Agent Platform). Hooks and `deny` and `ask` permission rules in `.claude/settings.json`, and `.mcp.json` servers, apply only in a session with one repository (`allow` rules and `additionalDirectories` don't apply in an Anthropic-hosted environment, which starts without workspace trust); a multi-repository session starts above the clones and reads neither. Skills enabled on your claude.ai account load too.

Not carried over: marketplaces a repo lists under `extraKnownMarketplaces` (in an Anthropic-hosted environment), `~/.claude/CLAUDE.md`, user-level skills and agents, plugins enabled only in user settings, MCP servers added at local or user scope (use `claude mcp add --scope project`), device MDM policy, and interactive logins such as AWS SSO.

A session with several repositories starts above the clones: from each repository's `.claude/settings.json` it takes only the plugins and marketplaces declared there, not hooks, permission rules or `env`, and reads no `.mcp.json`. A repo SessionStart hook doesn't run either; use a setup script instead.

### Self-hosted environments

A self-hosted environment runs cloud sessions on machines you provision, through a runner (`claude self-hosted-runner`). It is a public beta for Team and Enterprise; an Owner turns on **Allow self-hosted environments** on the Cloud environments admin page. It is unavailable with Zero Data Retention or the HIPAA configuration.

- **Model inference** uses the Anthropic API unless the runner is configured to send model requests to Amazon Bedrock or Google Cloud's Agent Platform. Checkouts, build artifacts and secrets stay on your machines; the conversation still goes to `api.anthropic.com`.
- **Repositories:** GitHub or GitHub Enterprise Server; a session started with an `--environment` dispatch can also use another git host.
- **Billing** is the same organization Claude Code usage as Anthropic-hosted sessions.
- **Runner lifecycle:** `--drain-wait-sec` holds shutdown for running sessions; after a turn the runner counts the session busy for at most `SELF_HOSTED_RUNNER_POST_TURN_SETTLE_MS` (default 7000). `--hold-idle-file` keeps an idle session while your host keeps changing that file, released anyway after `--max-hold-min` minutes (default 1440).
- **Orchestrator health**: `--health-host 127.0.0.1` binds the health endpoint, the orchestrator serves `/readyz`, and the runner warns at startup about hooks that can't run and host config that can't be read or can't be copied (fix the cause before the next update). When a session can't start, the error can say the repository couldn't be prepared or the branch or tag wasn't found.
- **Config and sign-in**: sessions use the cloud provider and sign-in command in `managed-settings.json`, billed to your cloud account, so delete any you don't want before updating. `--trust-workspace false` needs the allow rules, folders (full paths), sandbox hosts and model that sessions use in the host's `settings.json`. Config mounted read-only from a Kubernetes ConfigMap or Secret is read differently (review its settings, rules, hooks and `env`), and hook scripts there need `defaultMode: 0755`.
- **Wrapper scripts**: a `git` wrapper must allow `symbolic-ref`, `for-each-ref`, `version` and fetches into `refs/worktree/`. A runner wrapper script must pass on `--session-args-file`, `--sdk-url`, `CLAUDE_CONFIG_DIR`, `SESSION_INGRESS_URL`, `CLAUDE_RUNNER_API_BASE_URL` and `CLAUDE_CODE_RUNNER_FORWARDER_ORIGIN`, and start this version or newer. HTTP hooks behind a proxy (`--proxy-authorization-*`) with the Bash sandbox on need each hook's host in `sandbox.network.allowedDomains`. The orchestrator deletes the files it wrote to `--debug-dir` when it exits.

## Remote Control

Remote Control connects claude.ai/code or the Claude app to a local session. Code and files stay local; the conversation syncs through Anthropic over outbound HTTPS only, no inbound ports.

**Requirements**: any plan, with an Owner enabling the toggle on Team and Enterprise; a claude.ai login, since API keys and `claude setup-token` tokens don't work; on Enterprise with custom roles, both the cloud sessions and **Claude Code remote control** permissions; a direct connection to `api.anthropic.com`, blocked by Bedrock, Agent Platform, Foundry, a custom `ANTHROPIC_BASE_URL` or the Claude apps gateway; neither `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` nor `CLAUDE_CODE_DISABLE_FEATURE_FLAGS` set (`DISABLE_TELEMETRY` or `DO_NOT_TRACK` alone is fine from v2.1.283, unless the organization requires Trusted Devices, and they stop sessions auto-connecting through the admin default); and workspace trust: in an untrusted directory `claude remote-control` asks `Trust <directory>? [y/N]` and exits with `Workspace not trusted` when it can't ask.

Server mode, for many sessions: `claude remote-control` (alias `claude rc`; press space for a QR code; `claude remote-control --help` lists flags). Interactive session: `claude --remote-control "My Project"` or `--rc`; from an existing session, VS Code's prompt box or the Desktop Code tab, `/remote-control` or `/rc`. Server-mode flags: `--name`, `--spawn same-dir|worktree|session`, `--capacity <N>` (default 32), `--permission-mode`, `--settings <file>` (v2.1.321 or later; a path, applied to every session the server starts), `--chrome` / `--no-chrome` (Chrome is off by default in server sessions), `-d`/`--debug[=<filter>]`, `--verbose`, plus `--continue` with `--session-id <id>`, which restore sessions for about four hours after the server stops. `--sandbox` and `--no-sandbox` are removed and make the server exit with an error; turn sandboxing on in a settings file. Other global `claude` flags placed before `remote-control` stop the server starting. `--spawn worktree` also works with a `WorktreeCreate` hook; press `w` in the server terminal to switch between `same-dir` and `worktree`, which saves the mode for that folder. The server exits with status 4 when it stops by itself and 69 when it can't register.

- **Folders and sessions**: at claude.ai/code you pick a computer first, then a folder, including a subfolder of the one `claude remote-control` runs in (v2.1.334 or later). The session menu has Copy session ID for cloud and Remote Control sessions. Remote Control stops when the computer signs in to a different account. Running commands in a Remote Control session have **View live output**, and a session that waits for an answer you can only give on your computer says so (v2.1.326 or later).
- **Cloud session behavior**: some cloud sessions show live output for more commands while they run; files you have open usually update while Claude edits them; a message accepts more images; and Claude can tell when your network settings blocked a site, so it is less likely to try other sites. Archiving an idle cloud session usually skips the confirmation when background tasks are running, and archiving can stop them. When a session can't clone a GitHub repository, the error can name single sign-on, an IP allow list or a missing GitHub connection as the cause.
- **Auto-connect**: **Enable Remote Control for all sessions** in `/config` (Desktop: **Connect new sessions to Remote Control**), or `remoteControlAtStartup: true`. The `/config` toggle takes `on`, `off` or `default`; with `default`, the terminal asks before a default that is on takes effect. In user settings, `true` turns it on unless a higher-precedence source sets `false`; in MDM or a managed settings file it turns on even for developers who chose `off`; set only in server-managed settings, developers who chose `off` keep it off and those who haven't chosen are asked (v2.1.339 or later); project settings can only turn it off.
- **Fork**: select **Fork** in a session's menu at claude.ai/code (or fork from an earlier message) to branch an idle session into a new one; not possible for VS Code or Agent SDK hosts or a `--spawn session` server.
- **Resume and teleport**: `/resume` and `/teleport` disconnect Remote Control first when the session has a share link; run `/remote-control` to reconnect. In the Desktop app or VS Code, run `/remote-control` after resuming if it is off. Resuming in a second terminal prints `Remote Control not started here`; run `/remote-control` there to move it.
- **Connecting**: open the session URL, scan the QR code, or pick it in the app's Code tab.
- **Forking**: the Claude app can fork a Remote Control session into a background session on your computer ([[worktrees-and-background-work]]).
- **Push notifications**: in `/config`, enable **Push when Claude decides**, **Push when actions required**, or both. Outside server mode, `CLAUDE_CLIENT_PRESENCE_FILE` names a marker file; pushes for permission prompts and questions are skipped while it exists.
- **Limits**: one remote session per interactive process (server mode for more); keep the local process running (`tmux` on remote hosts); terminal-only commands like `/plugin` don't work remotely.
- **Diff pane**: on a branch ahead of the default branch it shows changes since the split, uncommitted edits included; otherwise only uncommitted changes.
- **Admin controls**: `disableRemoteControl: true` turns it off (remove it from your settings files to get Remote Control back), ZDR organizations can't enable it, and **Trusted Devices** (off by default; it also covers Computer access in Cowork) needs an enrolled device and a sign-in under 18 hours old, refreshed with a biometric or passkey check. On Team and Enterprise an Owner turns it on under Organization settings > Capabilities > Remote sessions; on Pro, Max and Ultra you turn on **Require trusted devices** yourself. HIPAA-configured organizations also can't enable Remote Control.

**Common errors**:

- `Remote Control requires a claude.ai subscription` (or `/remote-control requires…`): run `claude auth login` and remove any API key or `apiKeyHelper`.
- `requires a full-scope login token`: you're using a `CLAUDE_CODE_OAUTH_TOKEN` token; remove it from your shell environment or settings `env` block, run `claude auth login`, then restart Claude Code.
- `only available when using Claude via api.anthropic.com`: unset the provider or base-URL variable the message names.
- `disabled by your organization's policy`: check the Organization policy line in `claude doctor`.

## Mobile

The Claude app for iOS and Android is a client. Its **Code** tab reaches cloud sessions, projects and Remote Control sessions.

- Run `/mobile` to show a QR code that opens the app store.
- Sign in with the same claude.ai account as Claude Code, and the same organization if you belong to one.
- Bypass permissions can't be selected from the app.
- A link to `https://claude.ai/code/new` pre-fills the app's new-session page with URL-encoded `q` (or `prompt`), `repo` (`owner/name`), `branch` (needs `repo`), `mode` (`plan`, or `code` for Accept edits in a cloud session and Manual in a Remote Control session) and `model`. The app ignores `model` when the person can't choose it, their organization sets the model, or it supports Auto mode and their default doesn't. Without the app, the browser reads only the claude.ai/code pre-fill parameters.

## Troubleshooting

| Problem | Fix |
|---|---|
| Private repo missing | Install the Claude GitHub App on the account that owns it, or rerun `/web-setup` |
| New session couldn't start (prompt returned) | Check your connection or VPN, or wait and resend; check status.claude.com if it repeats |
| "Rewind to here" fails on all but the newest message | The self-hosted runner is older than v2.1.246; ask its operator to upgrade |
| Every cloud session fails authentication | Your org's IP allowlist blocks Anthropic-hosted sessions; ask Anthropic support for an exemption |
| `Remote Control session expired` on teleport | Run `/login` and confirm you're signed in to the session's owning account |
