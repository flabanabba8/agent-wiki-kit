---
title: Install and Set Up Claude Code
type: how-to
tldr: "Install, log in, update, uninstall"
sources:
  - raw/docs/changelog-2.1.339-to-2.1.341.md
  - raw/docs/official/setup.md
  - raw/docs/official/authentication.md
  - raw/docs/official/quickstart.md
  - raw/docs/official/overview.md
  - raw/docs/official/env-vars.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
related: ["[[overview]]", "[[settings]]", "[[troubleshooting]]", "[[cloud-providers]]", "[[environment-variables]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [install-claude-code, claude-code-login, update-claude-code, release-channel, uninstall-claude-code]
valid_until: 2027-03-15
---

# Install and Set Up Claude Code

This page covers installing the CLI, logging in, running a first session, keeping Claude Code updated, and removing it. The desktop app and IDE extensions have their own pages: [[desktop-app]] and [[ide-integrations]]. If something fails, see [[troubleshooting]].

## System requirements

| Requirement | Supported |
|---|---|
| OS | macOS 13.0+, Windows 10 1809+ or Windows Server 2019+, Ubuntu 20.04+, Debian 10+, Alpine Linux 3.19+ |
| Hardware | 4 GB+ RAM, x64 or ARM64 |
| Shell | Bash, Zsh, PowerShell, or CMD |
| Network | Internet connection required |
| Location | An Anthropic supported country |
| Account | Pro, Max, Ultra, Team, Enterprise, or Console. The free claude.ai plan has no Claude Code access |

The binaries for every platform are compiled ahead of time: they ignore `BUN_INSPECT` and most `BUN_OPTIONS` flags, and on Linux and macOS need a stack limit of at least 540 KB. On Linux, Claude Code may fail to start with `vm.overcommit_memory=2`, at some `ulimit -d` values under 7 GB, or as x64 under Rosetta with its cache on.

ripgrep usually ships with Claude Code. Git is optional; with it installed, `claude plugin eval` and uploads of a local repository to a cloud session need git 2.31 or later.

## Install

**Native installer (recommended).** It auto-updates in the background.

```bash
# macOS, Linux, WSL
curl -fsSL https://claude.ai/install.sh | bash
```
```powershell
# Windows PowerShell
irm https://claude.ai/install.ps1 | iex
```
```batch
:: Windows CMD
curl -fsSL https://claude.ai/install.cmd -o install.cmd && install.cmd && del install.cmd
```

If you see `The token '&&' is not a valid statement separator`, you're in PowerShell, not CMD. If you see `'irm' is not recognized`, you're in CMD, not PowerShell.

**Other methods:**

| Method | Command | Auto-updates? |
|---|---|---|
| Homebrew (stable channel) | `brew install --cask claude-code` | No. Run `brew upgrade claude-code` |
| Homebrew (latest channel) | `brew install --cask claude-code@latest` | No. Run `brew upgrade claude-code@latest` |
| WinGet | `winget install Anthropic.ClaudeCode` | No. Run `winget upgrade Anthropic.ClaudeCode` |
| apt / dnf / apk | Signed repos at `downloads.claude.ai`, each with `stable` and `latest` channels | No. Updates come through your system upgrade |
| npm | `npm install -g @anthropic-ai/claude-code` (needs Node.js 18+) | Upgrade with `npm install -g @anthropic-ai/claude-code@latest`, not `npm update -g` |

npm notes: the package installs the same native binary through a per-platform optional dependency, so your package manager must allow optional dependencies. Don't use `sudo npm install -g`.

**Pin a channel or version at install time** by passing it to the installer. The channel you choose becomes your auto-update default:

```bash
curl -fsSL https://claude.ai/install.sh | bash -s stable
curl -fsSL https://claude.ai/install.sh | bash -s 2.1.89
```

### Windows: native or WSL

| Option | Sandboxing | When to use |
|---|---|---|
| Native Windows | Not supported | Windows-native projects and tools |
| WSL 2 | Supported | Linux toolchains or sandboxed command execution |
| WSL 1 | Not supported | When WSL 2 is unavailable |

On native Windows you don't need Administrator. With Git for Windows installed, Claude Code uses Git Bash for the Bash tool. Without it, Claude Code runs shell commands through the PowerShell tool. If Git Bash isn't found, set its path in settings:

```json
{ "env": { "CLAUDE_CODE_GIT_BASH_PATH": "C:\\Program Files\\Git\\bin\\bash.exe" } }
```

For WSL, run the Linux installer inside the WSL terminal and launch `claude` there.

### Alpine and other musl distributions

Install the dependencies, then tell Claude Code to use the system ripgrep:

```bash
apk add bash curl libgcc libstdc++ ripgrep
```
```json
{ "env": { "USE_BUILTIN_RIPGREP": "0" } }
```

## Verify

```bash
claude --version     # prints e.g. "2.1.211 (Claude Code)"
claude doctor        # read-only install and settings diagnostics, no session started
```

Inside a session, `/doctor` runs a fuller setup checkup that can also fix problems.

## Log in

Run `claude` in a project directory. On first launch a browser window opens for login.

- If the browser doesn't open, press `c` to copy the login URL.
- If the browser shows a code instead of redirecting (common in WSL2, SSH, and containers), paste it at the `Paste code here if prompted` prompt.
- If `ANTHROPIC_API_KEY` is set, Claude Code skips the browser and asks you once to approve the key.
- If a short login URL shows an error or your script reads values from the URL, set `CLAUDE_CODE_FULL_SIGN_IN_LINK=1` (v2.1.330+) to print the full URL.
- Signing in with a Claude account also requests access to your claude.ai plugins.
- Use `/login` to switch accounts and `/logout` to sign out. Logging out also resets first-launch setup.

| Account type | How to sign in |
|---|---|
| Claude Pro, Max or Ultra | Your claude.ai account |
| Claude for Teams or Enterprise | The claude.ai account your admin invited. Teams includes SSO and server-managed settings; Enterprise adds domain capture, role-based permissions, and the compliance API |
| Claude Console | Your Console credentials. You can sign in with or without creating an API key |
| Amazon Bedrock, Google Cloud's Agent Platform, Microsoft Foundry | Set the provider's environment variables before running `claude`. You can also pick **3rd-party platform** at the login prompt, which starts a setup wizard for Bedrock and Agent Platform. See [[cloud-providers]] |
| Claude apps gateway | Corporate SSO through `/login` or from VS Code. See [[llm-gateways]] |
| Enterprise Admin Console | If an Owner turned on this sign-in for your organization's provider or gateway, run `claude auth login` in your shell and select your organization in the browser. The terminal shows `Signed in to the organization`. Vertex AI organizations can sign in with Google ([[cloud-providers]]) |

### Which credential wins

When several are present, Claude Code uses the first match:

1. Cloud provider credentials (`CLAUDE_CODE_USE_BEDROCK`, `CLAUDE_CODE_USE_VERTEX`, or `CLAUDE_CODE_USE_FOUNDRY` set)
2. `ANTHROPIC_AUTH_TOKEN` (sent as a Bearer header, for gateways)
3. `ANTHROPIC_API_KEY` (always used in `-p` mode, needs one-time approval in interactive mode)
4. `apiKeyHelper` script output
5. `CLAUDE_CODE_OAUTH_TOKEN`
6. Anthropic profile and federation credentials
7. Subscription OAuth from `/login`

While you are signed in to a Claude apps gateway, model requests use the gateway token instead of any credential in this list. If `/login` saved an API key and `CI` isn't set, Claude Code uses that key instead of any profile or federation source; `/logout` removes it. A common gotcha is a stale `ANTHROPIC_API_KEY` overriding your subscription. Run `unset ANTHROPIC_API_KEY`, then check `/status` to see which credential is active.

### Tokens for CI and scripts

```bash
claude setup-token                       # browser approval, prints a one-year OAuth token
export CLAUDE_CODE_OAUTH_TOKEN=your-token
```

The token requires a Pro, Max, Ultra, Team, or Enterprise plan. It can't start Remote Control or fetch claude.ai connectors. Bare mode (`--bare`) doesn't read it; use `ANTHROPIC_API_KEY` or `apiKeyHelper` there. See [[headless-mode]].

### Where credentials live

- **macOS:** the encrypted Keychain. If the Keychain rejects the write (for example, locked over SSH), `~/.claude/.credentials.json` with mode `0600`.
- **Linux:** `~/.claude/.credentials.json`, mode `0600`.
- **Windows:** `%USERPROFILE%\.claude\.credentials.json`.
- With `CLAUDE_CONFIG_DIR` set, the file lives under that directory.

**Login expiry.** A claude.ai login has two end dates. Run `claude auth status --text` and look for the `Sign-in` line (v2.1.318+), for example `Sign-in ends: between 2026-11-20 and 2026-11-23 (...)`. Sign in again with `/login` or `claude auth login` before the earlier date; using Claude Code doesn't extend the login. The line is absent for other credentials or when no date is known. Starting on the earlier date, startup shows `Your login expires in 3 days · run /login to renew`, but only when a claude.ai login is the active credential. When the later date is under 10 days away, `claude -p` with text output prints `Warning: this sign-in` on stderr.

When a Team or Enterprise login expires, Claude Code usually stops instead of continuing on a saved Console sign-in. After the login expires, run `/login`. Until then, requests fail with `Login reached its time limit` or `Login expired`, or use another saved credential such as an `ant auth login` profile, billed to its organization. `/status` shows a `Login` row reading `Expired — log in again`. A Remote Control session disconnects until you sign in; a background session in agent view stops making progress if no other credential is saved.

**Several accounts:** give each its own directory, e.g. `alias claude-work='CLAUDE_CONFIG_DIR=~/.claude-work claude'`; each directory has its own settings, history and login. Console sign-ins without an API key aren't kept apart, because they are stored outside the configuration directory.

Org-wide login restrictions (`forceLoginMethod`, `forceLoginOrgUUID`) and the provider allowlist `allowedProviders` (v2.1.285+) are covered in [[enterprise-admin]].

## First session

```bash
cd /path/to/your/project
claude
```

The prompt shows the version, model, and working directory. Try `what does this project do?`, then a small change. Type `/help` for commands, `/resume` to reopen a conversation, and `/init` to generate a starter CLAUDE.md ([[claude-md-and-memory]]).

From v2.1.283, interactive terminal and VS Code sessions start in auto mode; earlier versions do so only on Pro, Max, Ultra and Team plans. Press `Shift+Tab` to switch modes ([[permissions-and-modes]]).

| Shell command | Does |
|---|---|
| `claude` | Start interactive mode |
| `claude "task"` | Start with an initial prompt |
| `claude -p "query"` | One-off query, then exit |
| `claude -c` | Continue the most recent conversation in this directory |
| `claude -r` | Resume a previous conversation |

## Updates and release channels

Native installs check for updates at startup and periodically, download in the background, and apply on the next launch. `claude doctor` shows the last update attempt.

| Setting | Values | Effect |
|---|---|---|
| `autoUpdatesChannel` | `"latest"` (default), `"stable"` | `stable` is typically about a week old and skips releases with major regressions. Also settable in `/config` under **Auto-update channel** |
| `minimumVersion` | e.g. `"2.1.323"` | Floor for auto-updates and `claude update`, so switching to `stable` doesn't downgrade you |
| `DISABLE_AUTOUPDATER` (in `env`) | `"1"` | Stops background checks. `claude update` and `claude install` still work |
| `DISABLE_UPDATES` (env var) | `1` | Blocks every update path, including manual ones |
| `CLAUDE_CODE_PACKAGE_MANAGER_AUTO_UPDATE` | `1` | Claude Code runs the Homebrew or WinGet upgrade for you in the background |

```json
{ "autoUpdatesChannel": "stable", "minimumVersion": "2.1.323" }
```

Pin a minimum without downgrading when moving to `stable`: set `minimumVersion` to the output of `claude --version` along with `autoUpdatesChannel`, or in `/config` switch **Auto-update channel** to stable and choose the option to stay on your current version. Managed `minimumVersion` can't be overridden by user or project settings. Run `claude update` to update right away. Homebrew keeps old versions on disk; run `brew cleanup` now and then. Homebrew picks its channel by cask name (`claude-code` is stable, `claude-code@latest` is latest). To make Claude Code refuse to start outside a version range, admins use `requiredMinimumVersion` and `requiredMaximumVersion` in managed settings ([[enterprise-admin]]).

The native launcher on macOS and Linux is `~/.local/bin/claude`, a symlink into `~/.local/share/claude/versions/`. If you replace it with your own script, updates leave it alone: new versions still install under `versions/`, but your launcher decides which one runs, and `claude doctor` reports that the launcher `was not created by the native installer`. To hand control back, optionally copy your launcher elsewhere, list `~/.local/share/claude/versions/`, run `ln -sfn ~/.local/share/claude/versions/VERSION ~/.local/bin/claude` with a listed version, then run `claude doctor` and check the warning is gone.

## Install on network storage

A running session keeps reading its executable, so a binary truncated or deleted underneath it crashes the session (`Bus error` on Linux). With NFS homes shared by several machines: install on each machine's local disk (package manager or your own tooling); keep each version in its own directory, because `npm install -g` upgrades in place and deletes the old binary; delete an old version only when no machine can still run it; and set `DISABLE_UPDATES` (`DISABLE_AUTOUPDATER` alone still allows `claude update`). The native installer prunes `~/.local/share/claude/versions/` itself, keeping the launcher's target, versions running on this machine and the two newest; with a custom launcher it keeps every version.

## Verify binary integrity

Each release publishes a GPG-signed `manifest.json` with SHA256 checksums. Import the key from `https://downloads.claude.ai/keys/claude-code.asc`, confirm the fingerprint `31DD DE24 DDFA B679 F42D 7BD2 BAA9 29FF 1A7E CACE`, then run `gpg --verify manifest.json.sig manifest.json` and compare the binary's checksum. macOS binaries are signed by "Anthropic PBC" and notarized, and Windows binaries are signed by "Anthropic, PBC". Linux binaries aren't individually signed, but apt, dnf, and apk verify repository signatures automatically.

## Uninstall

| Install method | Remove with |
|---|---|
| Native (macOS/Linux/WSL) | `rm -f ~/.local/bin/claude` and `rm -rf ~/.local/share/claude` |
| Homebrew | `brew uninstall --cask claude-code` (or `claude-code@latest`) |
| WinGet | `winget uninstall Anthropic.ClaudeCode` |
| apt | `sudo apt remove claude-code`, then delete `/etc/apt/sources.list.d/claude-code.list` and `/etc/apt/keyrings/claude-code.asc` |
| dnf | `sudo dnf remove claude-code`, then delete `/etc/yum.repos.d/claude-code.repo` |
| npm | `npm uninstall -g @anthropic-ai/claude-code` |

To wipe configuration and history too, delete `~/.claude` and `~/.claude.json`, and per project `.claude` and `.mcp.json`. This deletes all settings, MCP configs, and session history. The VS Code extension, JetBrains plugin, and desktop app also write to `~/.claude/` and will recreate it, so uninstall them first. If `claude` still runs afterwards, a second install or an old shell alias is left over ([[troubleshooting]]).
