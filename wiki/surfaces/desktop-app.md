---
title: Claude Desktop App for Code
type: reference
tldr: "Desktop Code tab: sessions, panes, SSH, WSL"
sources:
  - raw/docs/official/desktop.md
  - raw/docs/official/desktop-quickstart.md
  - raw/docs/official/desktop-linux.md
  - raw/docs/official/desktop-wsl.md
  - raw/docs/official/commands.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[claude-code-on-the-web]]", "[[claude-projects]]", "[[chrome-and-computer-use]]", "[[worktrees-and-background-work]]", "[[permissions-and-modes]]", "[[enterprise-admin]]", "[[routines-and-scheduling]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [claude-desktop, desktop-code-tab, claude-desktop-linux, desktop-ssh-sessions, desktop-wsl-sessions]
---

# Claude Desktop App for Code

The app has chat, **Cowork** (longer agentic tasks in a sandboxed VM) and **Code**, which is Claude Code with a graphical interface.

The Code tab runs the CLI's engine and reads the same `CLAUDE.md`, settings, hooks, skills and MCP files. It bundles Claude Code and needs a Pro, Max, Ultra, Team or Enterprise subscription. Use it for parallel sessions in one window, side-by-side panes and visual diff review; use the CLI for scripting ([[headless-mode]]), since Desktop has no `--print` or `--output-format` equivalent.

## Install

- **macOS**: universal build for Intel and Apple Silicon. **Windows**: x64, or ARM64 on Windows 11 (Windows 10 ARM64 has its own installer). To update, use **Claude > Check for Updates...** on macOS or **Help > Check for Updates...** (press Alt first) on Windows.
- **Linux (beta)**: see [Linux beta](#linux-beta).

Then sign in and click **Code**.

## Start a session

Set four things in the row under the prompt box before your first message:

- **Environment**, the first control: **Local** (your machine), **Cloud** (Anthropic-managed, keeps running after you close the app — [[claude-code-on-the-web]]), **SSH** (a remote machine), **WSL** (a WSL distribution, Windows only). **New environment** at the bottom of its menu saves a local, SSH or cloud environment (local and SSH ones hold their folders, so the project-folder control disappears); `Cmd+Option+1`-`9` picks one and `Cmd+Option+0` opens the dialog. Desktop creates up to eight environments for you the first time you open the current layout.
- **Project folder**; cloud sessions pick repositories instead, each with its own branch selector. For many cloud sessions on one body of work, **Projects** in the sidebar lets Claude start and track them ([[claude-projects]]). **Add folder** under **+** adds a folder to a running local or SSH session.
- **Model**, from the picker toward the right end of the row.
- **Permission mode**, from the mode selector:

| Desktop label | Settings value | Notes |
|---|---|---|
| Manual | `default` | Asks before edits and commands |
| Accept edits | `acceptEdits` | Auto-accepts file edits and common filesystem commands; outside cloud sessions still asks before other commands that aren't read-only |
| Plan | `plan` | Explores and proposes a plan before starting the work; applies to the current session only |
| Auto | `auto` | Background safety checks instead of prompts, where auto mode is available |
| Bypass permissions | `bypassPermissions` | Pro/Max: enable in Settings → Claude Code. Team/Enterprise: organization policy only |

A mode you pick in a local session is remembered per folder and outranks a `permissions.defaultMode` in the project's `.claude/` settings. `dontAsk` is CLI-only; cloud sessions offer Accept edits, Plan and Auto. Auto needs Opus 4.6 or later, Sonnet 4.6 or later, Haiku 5.5 or a Fable model, and `disableAutoMode` in managed settings turns it off. Bypass permissions: Pro, Max and Ultra enable it in Settings; Team and Enterprise by policy only. The modes: [[permissions-and-modes]].

The **earlier layout** (Desktop older than v2.37337.0, or v3.1623.0 on a third-party provider with local sessions, v4.29.0 with sessions on your organization's infrastructure) shows the environment above the prompt box and has no session details panel or saved environments. After Claude replies, a gray suggested prompt can fill the empty box: Tab or Right arrow accepts it, and **Prompt suggestions** in Settings turns it off. Claude can also suggest a side task in the chat. On the current layout (local, SSH and cloud sessions) the buttons are **Start session**, **Options**, **Start all** and **Do it here**; the earlier layout shows a **Suggested task** card.

## Review and ship

- **Session details panel**: cards beside the chat (environment with a **Remote Control** switch, **Changes**, running work, **Context** usage); toggle it with **Hide/Show session rail** in the title bar (or under **View options** in the **⋯** menu; if the title bar shows an **Activity panel** button instead, click it).
- **Diff view**: click the `+12 -1` line counts on the **Changes** card (or **Changes** in the title bar), hover a line and click **+** to comment, then submit all with `Cmd+Enter` / `Ctrl+Enter`; Claude revises the code and shows a new diff.
- **Review**: enter `/code-review` in the prompt box; in local, SSH and WSL sessions findings appear as a **Code review** card with **Walk through in changes** and **Apply fixes** ([[ci-cd-and-code-review]]).
- **PR monitoring**: an opened PR appears on the **Changes** card with its CI status; its **⋯** menu has **Auto-fix** (in local sessions also answers new review comments from the repository owner, members, collaborators or GitHub Apps) and **Merge when ready**, which turns on GitHub auto-merge (squash unless the base uses a merge queue; disabled in SSH and WSL sessions, and the repository must allow auto-merge). Needs `gh` installed and authenticated; in SSH sessions set up `git` and `gh` on the remote machine before **Create PR**.

Other PR automation: [[ci-cd-and-code-review]].

## Arrange your workspace

Panes: chat, diff, browser, terminal, file, plan, tasks and subagent, plus the iOS Simulator on macOS. Drag a pane by its tab or top handle to move it or an edge to resize, pop one out into its own window, close the focused pane with `Cmd+\` / `Ctrl+\`, or open more with the pane buttons at the top of the session (a pane with no button is under **View options** in the **⋯** menu after the session title) or from **Show side panel**'s list or **+** menu. **Minimize** shrinks the terminal, Browser, simulator or a side chat into the session details panel or a floating corner (v4.0.0 or later).

- **Terminal** (local sessions only): `` Ctrl+` `` opens in the session's working directory, with the same environment Claude uses.
- **File pane**: click a path to open it; only local sessions can edit (inside the working directory, not view-only files like `.mcp.json`), and edits auto-save unless you clear **Auto save** in the pane's **⋯** menu. Cloud, SSH and WSL sessions are view-only. Right-click a path for **Open in** (VS Code, Cursor, Zed), **Attach as context** or **Copy path**.
- **Transcript view**: Normal (tool calls collapsed into summaries), Thinking (the same plus Claude's thinking; listed only once the session has produced thinking) or Verbose (every tool call and step, plus thinking); pick one from **Transcript view** in the **⋯** menu after the session title (or under **View options**), or cycle with `Ctrl+O`.
- **Context and usage**: the **Context** card shows window usage as a percentage (earlier layout: the usage ring); the usage ring in the row under the prompt box shows plan usage shared across surfaces; `/context` prints a breakdown.

| Shortcut (macOS; use Ctrl on Windows) | Action |
|---|---|
| `Cmd+N` / `Cmd+W` | New / close session |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / previous session |
| `Cmd+Shift+D` / `Cmd+Shift+B` | Toggle diff / Browser pane |
| `Cmd+;` | Open side chat |
| `Cmd+Shift+M` / `Cmd+Shift+I` / `Cmd+Shift+E` | Permission mode / model / effort menu |
| `Cmd+/` | Show all shortcuts |

Terminal shortcuts such as `Shift+Tab` don't apply in Desktop.

## Preview your app

Claude can start a dev server and open it in the **Browser pane**, taking screenshots, inspecting the DOM, clicking and filling forms to check its changes (auto-verify, on by default; you can also ask for a preview at any time).

Server configuration lives in `.claude/launch.json` at the root of the selected folder, JSON with comments:

```json
{
  "version": "0.0.1",
  "autoVerify": true,
  "configurations": [
    { "name": "web", "runtimeExecutable": "npm", "runtimeArgs": ["run", "dev"], "port": 3000, "autoPort": true }
  ]
}
```

Other fields: `cwd` (working directory); `env` (environment variables — the file is committed, so no secrets); `program` and `args` (run a script with `node`); `url` (a custom origin, or a server you already run).

`autoPort` controls port conflicts: `true` picks a free port and passes it as `PORT`, `false` fails with an error, unset asks once and saves your answer.

In a local session, click an HTML, PDF or video path in the chat to open it in the Browser pane. In SSH and WSL sessions Claude has no Browser tools (no auto-verify, no **Dev servers** menu), but clicking an HTML path previews it; charts that load libraries from the web stay empty, and **Export** saves the file for your browser. The `disableRemotePreviewScripts` managed setting (`true`, v5.1231.0 or later; set `parentSettingsBehavior` to `"merge"` if the computer has no Claude Code managed settings yet) stops those previews running scripts. **Keep cookies** in the pane's **⋯** menu persists logins across app quits (not for SSH); **Clear browsing data** wipes them; **Browser tools** in Settings turns the Browser off.

The Browser pane also browses external sites on a clean profile; outside Auto and Bypass permissions modes a permission card asks before Claude uses an unapproved site (**Allow once** for the current page, **Allow for this session** for up to 24 hours, **Always allow** for that site on your device, or **Deny**), and where auto mode is available its safety classifiers review Claude's write actions there. For work inside your own logged-in browser, use Claude in Chrome ([[chrome-and-computer-use]]).

## Manage sessions

- **Parallel sessions**: **+ New** (`Cmd+N`); turning on **Worktree** before you start isolates a session in a Git worktree ([[worktrees-and-background-work]]; off by default; earlier layout: the checkbox beside the branch), defaulting to `<project-root>/.claude/worktrees/`, with **Worktree location** (SSH: **Worktree folder** on the connection) and **Branch prefix** in Settings and `.worktreeinclude` copying gitignored files such as `.env` in.
- **Split view**: `Cmd`-click / `Ctrl`-click a session in the sidebar.
- **Archive**: open a session's menu in the sidebar and select Archive; **Auto-archive after PR merge or close** in Settings archives finished local sessions (not cloud or running ones). Uncommitted changes in an archived session's worktree can be lost: commit first, and copy ignored files such as `.env` out of the worktree, since they don't count as changes; Desktop removes a local worktree about 30 days after archiving or last opening.
- **Layout of the list**: the **Group and sort** icon (earlier layout: **Filter**) groups and sorts; **View all** then the **Archived** tab finds archived sessions (no tab: open the **Active** menu and select **Archived**). Hold Option/Alt-click a session for split view or Cmd/Ctrl-click for its own window.
- **Side chat**: `Cmd+;` or `/btw` asks a question with the session's context; answers aren't added to the main conversation automatically. Works in local, SSH, WSL and cloud sessions.
- **Tasks pane**: subagents, background shell commands and dynamic workflows running in the current session.
- **Work across sessions**: ask which session touched something, or have Claude message, rename or archive another. Claude sees the 20 most recently active local, SSH and WSL Code-tab sessions and always asks before archiving.
- **Open in** (the **⋯** menu after the session title or on its sidebar row): **Continue in cloud** starts a cloud session with the conversation carried over as a summary; **Open in** then an installed editor or file manager opens the folder.
- **Other devices**: a local session shows on claude.ai/code and the Claude apps once Remote Control connects it, via its **Remote Control** switch, `/remote-control`, or **Connect new sessions to Remote Control** in Settings. `disableRemoteControl` blocks it for every session on the computer; `remoteControlAtStartup: false` in managed settings stops auto-connect ([[claude-code-on-the-web]]). After the computer signs in to a different account, Remote Control in the desktop app starts without earlier messages that belong to the other account.
- **From the CLI**: `/desktop` moves the current terminal session into Desktop when signed in with a subscription, on macOS, Windows (ARM64 needs Claude Code v2.1.334 or later) and Linux outside WSL (v2.1.335 or later, graphical desktop, not in Docker, over SSH or in a background session); not with API keys, Bedrock, Agent Platform or Foundry. `claude --desktop` (v2.1.285 or later) opens Desktop on the current directory. Inside Desktop, `/resume` lists sessions started from the CLI.
- **Dispatch** is retired; to send work from your phone, see Claude Code on mobile.
- **Scheduled tasks**: [[routines-and-scheduling]].

## Environments

### Local

Computer use (macOS 14+ or Windows; Pro, Max and Ultra, and in public beta on Team and Enterprise with Desktop v18.33141.0 or later and an Owner enabling it in **Organization settings > Capabilities**) is switched on under **Settings > Capabilities**; background use needs macOS 15 or later; macOS also needs permission grants ([[chrome-and-computer-use]]).

The app doesn't always inherit your shell environment: launched from the Dock or Finder on **macOS** it reads only `PATH` and a fixed set of Claude Code variables from your profile; on **Windows** it inherits user and system variables but not PowerShell profiles.

Variables for local sessions go in a saved local environment (**Environment variables**, one `KEY=value` per line); only sessions started from it get them, and `~/.claude/settings.json` `env` reaches every local session. Dev servers get neither: set their secrets in your shell profile (macOS/Linux) or user variables (Windows), or in the local environment editor (the gear on your own computer's entry; values are stored encrypted). Desktop sets some variables itself: local sessions get `API_TIMEOUT_MS` of `900000` and Anthropic's `ANTHROPIC_BASE_URL` on a Claude account (use the third-party inference configuration for a gateway). Exported variables reach commands from v2.1.304. Turn off extended thinking with `MAX_THINKING_TOKENS` set to `0` in a saved local environment.

### SSH

**+ Add SSH connection** takes **Name** (optional; defaults to the host), **SSH Host** (`user@hostname` or a host from `~/.ssh/config`), **SSH Port** and **Identity File**. The remote host can run Linux, macOS or Windows (Microsoft OpenSSH Server, v2.31226.0 or later, less tested, terminal and sandbox limits); Desktop installs Claude Code and a helper under `~/.claude/remote/` on first connect (about 1 GB, not on a `noexec` mount, SFTP required, x86_64 or arm64). Add connections from the **SSH** tab of **New environment**; a `Host` from `~/.ssh/config` is honored through the OpenSSH client (7.6 or later; Windows needs v2.2553.0, OpenSSH 9.4 and the direct download, not the Store build), including `ProxyJump` and `ProxyCommand`; Desktop leaves agent and port forwarding off, so forward ports yourself with `ssh -N -L`. Without `ConnectTimeout` Desktop allows 30 seconds, retrying with 90 through a jump host. Set `HTTPS_PROXY` or `NODE_EXTRA_CA_CERTS` in the remote `~/.claude/settings.json` `env` for proxies and CAs. `sshHostCommands` entries (settings.json or managed settings; v3.6556.0 on macOS/Linux, v4.16336.0 on Windows) add a **Create Dev box**-style item that runs your command to make a machine. SSH links take `ssh_host`, `ssh_port`, `ssh_folder` and `q` (v2.110.0 or later).

- SSH sessions support permission modes, connectors, plugins and MCP servers. Desktop doesn't copy `~/.claude/skills/`, settings or hooks to the remote machine, and may omit a plugin's hooks there; set them up on the remote machine.
- Kerberos (`GSSAPIAuthentication yes`) works through the OpenSSH client; `GSSAPIDelegateCredentials` joins the forwarding settings Desktop leaves off.
- They read the managed settings file from the remote host, not your machine.
- Managed setting `disableSshSavedPasswords: true` (Desktop v1.49585.0+) stops Desktop offering to remember SSH passwords and from using saved ones when it connects; it doesn't delete them.
- A task keeps running on the remote machine while Desktop sleeps or disconnects (v2.31226.0 or later), unless the machine restarts or kills processes on logout, and the helper stops after 30 days without a connection (or sooner if the host's administrator sets a time limit). While disconnected, worktree edits (30 seconds) and connectors fail, and the helper buffers 16 MiB of output.

### WSL

**Requirements**: Windows 10 or 11 with WSL 2 (WSL 1 isn't supported), at least one installed distribution, and `git` inside that distribution.

Pick the distribution from the **WSL** section of the environment picker, then choose a folder using Linux paths. Use WSL when the repository lives on the distribution's filesystem; reaching it from Windows is slow and breaks file watching.

- **Works**: parallel sessions, side chats, diff review, PR status and worktrees.
- **Not available**: plugins; the file pane is view-only; if **+** shows **Add image** you can attach only images. The terminal and connectors are rolling out on Claude accounts; on third-party providers the terminal is absent, and **Connectors** is available from v7.37095.0.

## Extensions

- **Connectors** (local and SSH sessions): **+** → **Add connectors** (or **Connectors** → **Browse connectors**; with neither, **Plugins** in the sidebar) adds Google Calendar, Slack, GitHub, Linear, Notion and more — MCP servers with a graphical setup flow ([[mcp]]).
- **Skills**: type `/`, or **+** → **Slash commands**. Local sessions load `~/.claude/skills/` (SSH sessions read the remote host's); local and cloud sessions also load skills enabled for your claude.ai account, except local sessions when `disableSideloadFlags` is set.
- **Plugins** (local and SSH sessions): **+** → **Add plugins**, or **Plugins** → **Browse plugins** / **Manage plugins**. Not available in WSL sessions, nor in cloud sessions, which also don't install plugins a repo's `.claude/settings.json` declares ([[plugins]]).
- **MCP**: local Code sessions also load servers from `claude_desktop_config.json`, and on a name clash that definition wins. The standalone CLI doesn't read it; run `claude mcp add-from-claude-desktop` to import those servers.

## Linux beta

Requires Ubuntu 22.04+ or Debian 12+ on x86_64 or arm64. Install from Anthropic's apt repository so updates arrive with your normal package upgrades:

```bash
sudo curl -fsSLo /usr/share/keyrings/claude-desktop-archive-keyring.asc https://downloads.claude.ai/claude-desktop/key.asc
gpg --show-keys /usr/share/keyrings/claude-desktop-archive-keyring.asc   # expect 31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/claude-desktop-archive-keyring.asc] https://downloads.claude.ai/claude-desktop/apt/stable stable main" | sudo tee /etc/apt/sources.list.d/claude-desktop.list
sudo apt update && sudo apt install claude-desktop
```

- **Launch**: open **Claude** from the application launcher, or run `claude-desktop`. Don't launch it as root.
- **Sign in**: with a claude.ai subscription or SSO. For an API key, Bedrock, Agent Platform, Foundry or a gateway, use Claude Desktop on 3P. Sign-in persists only with an unlocked keyring: install `gnome-keyring` where none exists, remove it on KDE Plasma, which has KDE Wallet.
- **Repository**: the `.deb` carries the signing key and registers the apt repository unless `CLAUDE_DESKTOP_ADD_REPO` turns that off.
- **Updates**: it doesn't update itself; run `sudo apt update && sudo apt upgrade`.
- **Not yet available on Linux**: computer use and Fedora or RHEL.
- **Cowork on Linux** needs hardware virtualization enabled in firmware, the QEMU and UEFI packages apt installs as recommendations, and membership in the `kvm` group (`sudo usermod -aG kvm $USER`, then log out and back in).

## Enterprise controls

The admin console at claude.ai/admin-settings/claude-code toggles Code in the desktop, Code in the web, Remote Control and Bypass permissions mode. Desktop reads these managed settings keys:

| Key | Effect |
|---|---|
| `sshConfigs` | Pre-configured SSH connections users can't edit (each needs `id`, `name`, `sshHost`) |
| `sshHostAllowlist` | Host patterns such as `*.devboxes.example.com`. An empty array disables SSH. Managed settings only, Desktop only |
| `disableDesktopLocalSessions` | `true` turns off Code sessions that run on the device |
| `browserExternalPageTools` | `"disabled"` stops Claude's tools from reading or acting on external Browser pages; in Cowork and chat it also stops them on any built-in browser page, localhost included |
| `disableBrowserExternalNavigation` | `true` blocks all external navigation in the Browser pane; SSH and WSL HTML files in the file pane stop running scripts too (v7.37095.0 or later); in Cowork and chat it turns the built-in browser off |
| `disableMobileSimulatorTools` | `true` removes Claude's control of the iOS Simulator pane |
| `disableRemotePreviewScripts` | `true` stops HTML files opened in SSH and WSL sessions running scripts: Browser pane v5.1231.0 or later, file pane v7.37095.0 or later |
| `desktopMcpServersListScope` | Where managed `allowedMcpServers` and `deniedMcpServers` lists apply to MCP servers users add in the desktop app (v6.28899.2 or later) |
| `managedMcpServers` | Pushes MCP servers (`http`, `sse` or `stdio`, optional `toolPolicy`) to all users of Claude Desktop on 3P, via Desktop's device management policy or a Claude apps gateway policy's `desktop` block |
| `model` | Model ID that new local sessions start on (**Set by admin** in the picker); users can still pick another |
| `sshHostCommands` | Pre-configured on-demand SSH entries (Claude Code managed settings or MDM, not Desktop's own policy); `disableAllHooks` turns them off |

Policy delivery depends on session type: **cloud sessions** receive server-managed settings, not files on the device; **SSH sessions** read the managed settings file on the remote host.

MDM configuration uses the `com.anthropic.claudefordesktop` preference domain on macOS and the registry path `SOFTWARE\Policies\Claude` on Windows. General policy delivery: [[enterprise-admin]].

## Not available in Desktop

- Agent teams (use dynamic workflows, or have Claude message your other sessions)
- Inline code suggestions
- Code Mode (experimental; Desktop sessions start without it even if set in settings; use the CLI)
- `--print` scripting and the `dontAsk` mode

Commands that open a terminal dialog behave differently: those with no argument form, such as `/permissions`, reply `isn't available in this environment`; `/config` opens Settings instead.

## Troubleshooting

| Problem | Fix |
|---|---|
| `Error 403: Forbidden` in the Code tab | Sign out and back in, confirm a paid plan, quit the app fully and reopen |
| Tools like `npm` not found | Fix `PATH` in your shell profile and restart the app, or set it in the local environment editor |
| "Branch doesn't exist yet" for a cloud branch | `git fetch origin <branch-name>`, then `git checkout <branch-name>` |
