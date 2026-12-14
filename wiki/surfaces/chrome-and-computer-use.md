---
title: Claude in Chrome and Computer Use
type: how-to
tldr: "Browser automation and screen control"
sources:
  - raw/docs/official/chrome.md
  - raw/docs/official/computer-use.md
  - raw/docs/official/desktop.md
  - raw/docs/official/vs-code.md
  - raw/docs/official/cli-reference.md
  - raw/docs/changelog-2.1.275-to-2.1.278.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[desktop-app]]", "[[ide-integrations]]", "[[mcp]]", "[[sandboxing-and-security]]", "[[permissions-and-modes]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [claude-in-chrome, browser-automation, computer-use, screen-control, chrome-extension]
---

# Claude in Chrome and Computer Use

Claude Code has two ways to operate graphical interfaces:

- **Claude in Chrome** drives your real, logged-in browser through an extension.
- **Computer use** clicks, types and takes screenshots in native apps on your desktop.

Computer use is the broadest and slowest option, so Claude tries more precise tools first:

1. An MCP server or connector for the service ([[mcp]])
2. Bash, for shell tasks
3. The Desktop Browser pane or Claude in Chrome, for browser work when available
4. The iOS Simulator pane, for iOS apps in Desktop
5. Computer use, for everything else: native apps, simulators and tools with no API

| | Claude in Chrome | Desktop Browser pane | Computer use |
|---|---|---|---|
| Surfaces | CLI, VS Code | Desktop app | CLI (macOS), Desktop (macOS, Windows) |
| Identity | Your browser's logins | Clean profile, no logins | Whichever apps you approve |
| Plans | Pro, Max, Ultra, Team, Enterprise | Paid plans with Desktop | Pro, Max, Ultra; public beta on Team and Enterprise |
| Setup | Extension plus `claude --chrome` | Built in | `/mcp` in the CLI, or the Settings toggle in Desktop (**Enable computer use** under **Settings > Capabilities**) |

The Desktop Browser pane is covered in [[desktop-app]].

## Claude in Chrome

### Requirements

- **Browser**: Google Chrome or Microsoft Edge. Claude Code also detects the extension in Brave, Arc, Vivaldi and Opera. It isn't supported in WSL.
- **Extension**: Claude in Chrome version 1.0.36 or later, from the Chrome Web Store.
- **Account**: a direct Anthropic plan, signed in with `/login`; the extension must be signed in to the same claude.ai account and organization as Claude Code (`/status` shows the `Organization` row).
  - API-key auth and `claude setup-token` tokens keep the integration off, even with `--chrome`.
  - It isn't available through Bedrock, Agent Platform or Foundry.
  - Enterprise organizations with HIPAA have it off by default; an Owner can turn it on under **Organization settings > Claude in Chrome**, though the BAA doesn't cover data sent to third-party sites through it. With Zero Data Retention it is unavailable in Claude Code and `/chrome` reports `Claude in Chrome is disabled by your organization's policy`.

### Set up

```bash
claude --chrome
```

The first launch shows a one-time intro dialog. After that, ask for a browser task, for example: "Go to code.claude.com/docs, click the search box, type hooks, and tell me what results appear." Permission prompts start with `Claude in Chrome wants to` and let you allow all actions on that site for the session.

- **`/chrome`**:
  - Shows connection status.
  - **Reconnect extension** restores a dropped connection.
  - Lets you choose among connected browsers; Claude keeps your choice when another browser connects.
  - The option that turns Chrome on by default loads browser tools in every session, which costs context; the CLI and VS Code share the setting (in VS Code it's a switch after typing `/chrome`, and from v2.1.287 each session then connects at start instead of on `@browser`). The "Claude in Chrome extension detected" startup dialog sets it too: **Yes, use my browser** turns it on, **No, keep browser tools off** (or Esc) turns it off. `claude --no-chrome` turns the integration off for one CLI session while the setting stays on.
- **Install prompt**: if Claude needs a browser and finds no extension, an interactive session offers **Install extension**, **Not now** or **Don't ask again**. The prompt is suppressed when `deniedMcpServers` blocks the `claude-in-chrome` server, or when a `managed-mcp.json` is deployed without allowing Claude in Chrome alongside the managed set.
- **VS Code**: no flag is needed. Type `@browser` followed by the task; `/chrome` or **Claude in Chrome** in the Customize menu checks and manages the connection, with a claude.ai sign-in ([[ide-integrations]]).
- **Permissions**: a project's settings files can't turn Claude in Chrome on: `CLAUDE_CODE_ENABLE_CFC` set in a project's `env` is ignored with a warning; use `--chrome`, `/chrome` or user settings. Approve a site when Claude Code asks; in auto mode, a browser call the classifier approves can skip the extension's per-site check unless your rules deny the site. In VS Code the prompt is a card in the chat panel. In plan mode, recording a GIF or opening a new tab also prompts first ([[permissions-and-modes]]).
- **Tool list**: run `/mcp`, select `claude-in-chrome`, then **View tools**.

### How it behaves

Claude opens tabs in a visible Chrome window and groups them into a tab group for the session.

- `/clear` closes the group, including open pages.
- Exiting, or switching sessions with `/resume`, closes the group only if it holds nothing but empty tabs.

When Claude hits a login page or CAPTCHA, it pauses and asks you to handle it.

Typical uses:

- **Live debugging**: "Open the dashboard page and check the console for any errors when the page loads." Name the patterns you care about, because console logs are verbose.
- **Testing local apps**: submit a form on `localhost:3000` with invalid data and check that the error messages appear.
- **Authenticated web apps**: write in Google Docs, Gmail or Notion without API connectors.
- **Form filling and extraction**: enter rows from a local CSV into a web CRM, or scrape product listings into a CSV file.
- **File uploads**:
  - Up to 10 MB of files per upload.
  - `Read` deny rules also block uploading the file.
  - Files with multiple hard links (common inside `node_modules`) are refused; upload a copy instead.
  - Files or folders named like credentials (`.env`, `.pem`, `.key`, anything under `.ssh`) are refused (v2.1.293 or later).
- **GIF recordings and screenshots saved to disk**. Recordings capture account details on logged-in pages, so review them before sharing.

### Troubleshooting

| Error | Fix |
|---|---|
| "Browser extension is not connected" or "No browsers are connected" | Check that the extension is installed and signed in to the same account and organization as Claude Code (if not, log out of the extension and back in; this loses its saved shortcuts and scheduled tasks), restart Chrome and Claude Code, then run `/chrome`. If your organization uses IP allowlisting, route `bridge.claudeusercontent.com` through your allowlisted egress |
| Extension "Not detected" in `/chrome` | Install or enable it in `chrome://extensions` |
| "No tab available" | Ask Claude to open a new tab and retry |
| "Receiving end does not exist", or tools stop after idle time | The extension's service worker went idle: `/chrome` → "Reconnect extension" (restarts a failed connection from v2.1.290) |
| Browser commands stop responding | Dismiss any JavaScript alert, confirm or prompt dialog blocking the page |

First-time setup writes a native messaging host file, which Chrome reads only at startup. If the extension isn't detected on the first try, restart Chrome. If it's still missing, check that the file `com.anthropic.claude_code_browser_extension.json` exists:

- **macOS**: `~/Library/Application Support/Google/Chrome/NativeMessagingHosts/`
- **Linux**: `~/.config/google-chrome/NativeMessagingHosts/`
- **Windows**: the registry key `HKCU\Software\Google\Chrome\NativeMessagingHosts\`

On Windows, an `EADDRINUSE` named-pipe conflict means another process holds the pipe. Close other Claude Code sessions that might be using Chrome and restart Claude Code.

## Computer use

Computer use is available on Pro, Max and Ultra plans, and in public beta on Team and Enterprise.

- In the CLI it requires macOS 14 or later.
- On Team and Enterprise, the CLI needs Claude Code v2.1.336 or later, Desktop needs v18.33141.0 or later, and an Owner must turn on computer use for the organization.

- It needs claude.ai auth and an interactive session, so it doesn't run with `-p`.
- It isn't available in the Linux desktop app.

### Enable

**CLI (macOS only)**

1. If Claude Code asks **Turn on computer use?** during a task, choose **Turn on** to allow it in all projects except those where you disabled it in `/mcp`. **Not now** lets it ask again later; **Turn off** stops it asking until you enable it in `/mcp`. To enable it yourself, run `/mcp`, select the built-in `computer-use` server and choose **Enable**.
2. On first use, grant two macOS permissions, then select **Try again**. You may need to restart Claude Code after granting Screen Recording.
   - **Accessibility** lets Claude click, type and scroll.
   - **Screen Recording** lets Claude see the screen.

**Desktop (macOS and Windows)**

- In Settings, go to **Capabilities** and turn on **Enable computer use**. On Windows it takes effect immediately; macOS also needs the two permissions above.
- Desktop adds a personal denied apps list (set under **Denied apps** in Settings; the macOS CLI uses that list too, from Claude Code v2.1.339) and an **Unhide apps when Claude finishes** toggle.
- On macOS 15 or later, computer use runs in the background on approved apps while you keep working; to go back, change **How Claude uses the apps you allow** in `/config`.
- On macOS, turning computer use on in `/mcp` first asks in a dialog with its warnings (people who already have it on aren't asked). App approvals end after 2 hours without computer use (30 minutes for the clipboard and system shortcuts) and always 24 hours after you approve (v2.1.335+).

### App approval and control tiers

Enabling computer use grants no app access by itself. The first time Claude needs an app in a session, you choose **Allow for this session** or **Deny**. The prompt also shows any extra permissions requested, such as clipboard access, and how many apps will be hidden.

| Tier | What Claude can do | Applies to |
|---|---|---|
| View only | See the app in screenshots | Browsers, trading platforms |
| Click only | Click and scroll, but not type or use shortcuts | Terminals, IDEs |
| Full access | Click, type, drag, use shortcuts | Most other apps |

Apps with broad reach get an extra warning before you approve them:

- Terminals and IDEs: "Can run commands on your computer"
- Finder: "Can open, change, or delete any file, and run apps and scripts"
- System Settings: "Can change system settings"

Approve Finder to let Claude click the desktop, the Dock or a Finder window.

### How it runs

- **One session at a time**: a session takes a lock at its first computer use action and releases it when the session exits. A second session gets "Computer use is in use by another Claude session".
- **Other apps are hidden** while Claude works and restored when the turn ends. Your terminal stays visible but is excluded from screenshots.
- **Screenshots are downscaled automatically.** A 3456×2234 Retina capture becomes roughly 1372×887. If text is too small for Claude to read, enlarge it in the app rather than changing your display resolution.
- **Stopping**: press `Esc` to stop the turn and restore the hidden apps; if Claude keeps working, press `Ctrl+C` in the terminal. The session keeps the lock until it exits.

### Safety

Computer use isn't sandboxed like the Bash tool ([[sandboxing-and-security]]). It acts on your real desktop with whatever you approve. The built-in guardrails are:

- per-app approval for each session
- warnings on apps with shell, file or system-settings reach
- the terminal excluded from screenshots
- a global `Esc` to abort
- the single-session lock

Claude also flags potential prompt injection from on-screen content.

Example prompt: "Build the MenuBarStats target, launch it, open the preferences window, and verify the interval slider updates the label. Screenshot the preferences window when you're done."

**`computer-use` missing from `/mcp`?** Check that:

- you're on macOS 14 or later
- your plan includes computer use (confirm with `/status`)
- you're signed in through claude.ai, not a third-party provider
- the session is interactive
- on Team or Enterprise, you run Claude Code v2.1.336 or later (`claude --version`) and an Owner has turned on computer use; then start a new session

**macOS permission prompt keeps coming back?** Quit Claude Code completely, then confirm your terminal app is listed and enabled under Privacy & Security > Screen Recording.
