---
title: IDE Integrations (VS Code and JetBrains)
type: reference
tldr: "VS Code extension and JetBrains plugin setup"
sources:
  - raw/docs/official/vs-code.md
  - raw/docs/official/vs-code-guide.md
  - raw/docs/official/vs-code-settings.md
  - raw/docs/official/vs-code-troubleshooting.md
  - raw/docs/official/jetbrains.md
  - raw/docs/official/cli-reference.md
  - raw/docs/official/commands.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[install-and-setup]]", "[[permissions-and-modes]]", "[[mcp]]", "[[plugins]]", "[[chrome-and-computer-use]]", "[[desktop-app]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [vs-code-extension, jetbrains-plugin, cursor-extension, ide-mcp-server, claude-code-in-intellij]
---

# IDE Integrations (VS Code and JetBrains)

The **VS Code extension** is a graphical chat panel that also installs in Cursor and other forks. The **JetBrains plugin** runs the `claude` CLI in the IDE's terminal. Both run a hidden local MCP server named `ide` for native diffs, selection context and diagnostics.

| | VS Code extension | JetBrains plugin |
|---|---|---|
| Interface | Graphical panel (terminal mode optional) | CLI in the integrated terminal |
| Bundles the CLI | Yes, a private copy that is not put on PATH | No, so install the CLI first |
| Focus / launch | `Cmd+Esc` / `Ctrl+Esc` (`Alt+Y` on Windows, v2.1.335 or later) toggles focus | `Cmd+Esc` / `Ctrl+Esc` opens Claude Code |
| Insert file reference | `Option+K` / `Alt+K` inserts `@app.ts#5-10` | `Cmd+Option+K` / `Alt+Ctrl+K` inserts `@src/auth.ts#L1-99` |
| Model-visible IDE tools | `mcp__ide__getDiagnostics`, `mcp__ide__executeCode` | `mcp__ide__getDiagnostics` |

Both work with any paid Claude subscription (Pro, Max, Ultra, Team, Enterprise) or a Claude Console account; the standalone CLI install is in [[install-and-setup]].

## VS Code extension

### Install and open

- Requires VS Code 1.94.0 or later.
- Install "Claude Code" from the Extensions view or the Open VSX Registry; it works in Cursor and forks such as Devin Desktop or Kiro. The extension's version number is the bundled Claude Code version, so a feature needing v2.1.286 needs extension 2.1.286 or later. In an editor that can't install it, run `claude` in the integrated terminal; for dev containers see the devcontainer docs.
- Open Claude from the Spark icon in the Editor Toolbar (shown only when a file is open), the Activity Bar sessions list, or the Command Palette.
- If `ANTHROPIC_API_KEY` is set but you get the sign-in screen, launch VS Code with `code .` so it inherits your environment.
- Typing `claude` in the integrated terminal requires the standalone CLI install, because the bundled copy is private.

### Prompt box

- **Permission modes**: click the mode indicator to switch between Auto, Manual, Plan and Accept edits. From Claude Code v2.1.283 Auto is the built-in starting mode; earlier versions only on Pro, Max, Ultra and Team. Plan opens the plan as a Markdown document that you can comment on inline. What each mode does is in [[permissions-and-modes]].
- **Model and effort**: click the model name or choose **Switch model** from the `/` menu. Typing `/model` alone opens the picker (v2.1.284 or later); `/effort` without a level opens the same picker. An **Effort** row appears for models that support effort levels, with an **Ultracode** switch under it when dynamic workflows are enabled and the model supports it; a level other than `max` is saved as that model's default under `modelSettings` in user settings, while `max` lasts one session.
- **Command menu** (`/`):
  - attach files and a **Thinking** switch in the Model section (absent on models where thinking can't be turned off; set `showThinkingSummaries` to `true` and reload to see summaries behind `Thought for 12s` labels)
  - a Customize section for MCP servers, commands, output styles, hooks, permissions and plugins, plus **Memory** (auto-memory toggles, memory folders, and viewing, editing or deleting a saved memory) and **Instructions** (editing the CLAUDE.md files)
  - hooks and permission rules that come from managed settings or plugins are read-only there
- **Context**:
  - Selected text is sent automatically, except from files matching `files.exclude`, `search.exclude` or (with `respectGitIgnore` on) `.gitignore`, where Claude gets at most the path (chat panel only; the integrated terminal can still receive it, so add a `Read` deny rule). The open file's name is sent too. Turn off `attachSelection` (v2.1.300 or later) or `attachOpenFile` (v2.1.271 or later) to stop either, in the panel and in the integrated terminal; `Option+K` / `Alt+K` still inserts a selection as an @-mention.
  - Type `@` for fuzzy file or folder mentions, and `@terminal:name` to include a terminal's output. Right-click files or folders in the Explorer and choose **Claude Code: Add to Chat** to @-mention them (v2.1.327 or later).
  - Type `@browser` for Chrome tasks ([[chrome-and-computer-use]]).
  - Paste images, or hold `Shift` while dragging files in. An image can be sent without text. A paste over 800 characters or 2 line breaks is marked so Claude can tell it from typing, and invisible Unicode formatting characters are stripped.
- **Indicators**:
  - a context-window meter, shown once usage passes `contextUsageThreshold` (50% by default; v2.1.330 or later)
  - a prompt-cache clock that counts down the cache lifetime and turns red once the cache has likely expired
  - an agent count such as **2 agents**, which opens a map of subagents, background shells and other running tasks, each with a Stop; typed `/tasks` opens the same map, and typed `/workflows` does too (v2.1.330 or later)
- **Side questions**: `/btw <question>` answers in a side panel without adding to the conversation (v2.1.227 or later).
- **Suggested prompts**: gray italic text in the empty prompt box; `Tab` accepts it, and `promptSuggestionEnabled: false` in `~/.claude/settings.json` (or `CLAUDE_CODE_ENABLE_PROMPT_SUGGESTION` set to `false`) turns it off. Each costs a short background request.
- **Bookmarks**: **Bookmark response** on a response, reviewed in the Bookmarks panel or with `/bookmarks` (v2.1.286 or later).
- **Files Claude sends you**: over Remote Control, the `SendUserFile` tool shows a row you click to open the file (v2.1.295 or later); network-host paths aren't linked.
- **New look extras**: Claude can suggest a follow-up as a suggested task that one click starts in a new session, and can rename its session when you ask or the topic clearly changes. Ctrl+F (Cmd+F on macOS) finds in the chat, MCP servers that ask for input get a form, and commands switch to the next or previous session and jump to your next or previous prompt. The session list search also finds text in messages, with Delete for sessions and Archive Sessions for groups. Rewinding continues in the same tab, with the later messages in an archived copy, and the Up key keeps your draft. `@~/` and `@../` list files outside the workspace. `/effort` without a level opens the model picker, which has the Effort slider.
- **Typing and windows**: permission prompts and questions leave the keyboard in the message box, so you can keep typing when one appears. Replies in remote windows (SSH, WSL, dev containers) show as Claude writes. When chat tabs don't come back after a window reloads following a lost remote connection or a crash, a notification offers to reopen them. On Amazon Bedrock, the AWS sign-in link and code show in the chat while you wait.
- **Diagrams**: `mermaid` code blocks render as diagrams once the new look is on (`newLook`, v2.1.334 or later); a diagram that can't be drawn shows its source.
- **Math**: LaTeX in responses is typeset from v2.1.301 (`$$ $$`, `\[ \]`, `$ $`, `\( \)` and fenced `math` blocks), not in terminal mode.
- **Stop**: stopping Claude ends the turn (`Esc` does so unless `escapeStopsClaude` is off, v2.1.330 or later); background agents keep running until they finish or you stop them from the map (v2.1.286 or later).
- **Focus view**: `Ctrl+Option+F` / `Ctrl+Alt+F` hides tool calls and thinking behind expandable rows.
- **Typed commands open dialogs**:
  - `/usage` opens Account & usage; on Vertex, Bedrock, Foundry and API keys it shows session cost and tokens instead of plan limits, plus recommendations such as trimming a large `CLAUDE.md` with a **Fix** button (v2.1.305 or later, hidden while Remote Control is connected).
  - `/plugins` opens the plugin manager with user, project or local scopes ([[plugins]]); `/mcp` adds, removes, enables and authenticates servers ([[mcp]]).
  - `/status`, `/sandbox`, `/chrome`, `/export`, `/skills` (each skill's visibility, such as **On** or **Name only**, changeable except on **locked** rows), `/tasks`, `/copy`, `/logout`, `/hooks`, `/memory` (view, edit and delete saved memories) and `/rewind` open their dialogs; `/plan` enters plan mode (with a task, starts planning it) or shows the plan; `/plan open` opens the plan file.
- **Billed classifier fallback**: when auto mode falls back to billed classifier requests, the VS Code and JetBrains panels ask Continue or Stop.

### Sessions, tabs and checkpoints

- **Session history** has **Local** and **Cloud** tabs. The Cloud tab lists cloud sessions (only the open folder's repository when it is a GitHub repo) and your Remote Control sessions; a Remote Control session from the open folder reopens the local conversation instead of downloading a copy ([[claude-code-on-the-web]]). It needs a Claude.ai subscription sign-in, and changes to a downloaded copy are not synced back. Clicking a conversation that another Claude process still has open shows a notice with **Open here anyway** (wait about 10 minutes if the extension just restarted); `claudeProcessWrapper` skips the check.
- **Filter**: **Active** and a status funnel (**Needs input**, **Working**, **Completed**, **Open**, **Closed**) narrow the Activity Bar list (v2.1.271 or later); archived sessions are hidden while a filter is on.
- **Auto-archive**: sessions inactive for 14 days move to **Archived sessions** unless they are open, unread or grouped; the **Archived sessions** header can unarchive all at once, and with v2.1.336 or later sending a prompt in an archived session restores it. Change this with `archiveInactiveSessions` (`1`, `2`, `7`, `14`, or `0` to turn it off).
- **Parallel conversations**: use **Open in New Tab** (`Cmd+Shift+Esc` / `Ctrl+Shift+Esc`; `Shift+Alt+Y` on Windows, v2.1.335 or later), which opens beside your current editor group, or **Open in New Window**. A blue tab dot means a pending permission request; orange means Claude finished while hidden.
- **Shared history**: the extension and CLI share conversation history, so `claude --resume` in a terminal can pick up an extension conversation.
- **Reviewing edits**: the proposed-change diff has **Accept this change** / **Reject this change** buttons under each change (also **Accept/Reject Change at Cursor** in the Command Palette); diffs over 100 changes are reviewed as a whole file.
- **After a reload**: Claude continues an interrupted step (`continueAfterReload`); a step interrupted in plan mode stops with a notice instead. A conversation whose last two opens didn't finish stays closed with an **Open it anyway** notice. `CLAUDE_CODE_RESUME_*` variables have no effect in the panel.
- **Fork from the latest message**: type `/fork` in the prompt box once Claude finishes; text after it, as in `/fork try the other approach`, waits unsent in the fork's prompt box (v2.1.330 or later).
- **Rewind**: hover a message and choose **Fork session from here**, **Rewind code to here**, or **Fork session and rewind code** ([[sessions-and-checkpoints]]).

### Key extension settings

| Setting | Default | Purpose |
|---|---|---|
| `useTerminal` | `false` | Launch the CLI-style interface instead of the panel |
| `initialPermissionMode` | unset | `default`, `plan`, `acceptEdits`, `bypassPermissions` (`manual` is an alias for `default`). Read from user settings only |
| `preferredLocation` | `panel` | `sidebar` or `panel`; **New session** in an editor tab follows it |
| `autosave` | `true` | Save files before Claude reads or writes them |
| `useCtrlEnterToSend` | `false` | Send with Ctrl/Cmd+Enter |
| `enableNewConversationShortcut` | `false` | Cmd/Ctrl+N starts a conversation |
| `environmentVariables` | `[]` | Env vars for the Claude process |
| `disableLoginPrompt` | `false` | Skip auth prompts (third-party providers) |
| `allowDangerouslySkipPermissions` | `false` | Add Bypass permissions to the mode selector |
| `claudeProcessWrapper` | unset | Executable that launches Claude, such as a separately installed `claude` |
| `attachSelection` / `attachOpenFile` | `true` | Send your selected text / open file with messages |
| `openSessionsInActiveGroup` | `false` | Open tabs from the sessions list in the active group when no group has Claude tabs (v2.1.335 or later) |
| `newLook` | on for new installs | Use the new look; needs a window reload, set on the User tab (v2.1.333 or later) |
| `promptSuggestions` | `true` | Show a suggested next prompt after Claude replies (v2.1.326 or later) |
| `lockEditorGroups` | `true` | Lock the editor groups Claude opens tabs in, so your files open elsewhere |
| `scrollToBottomOnSend` | `true` | Scroll to the bottom when you send |
| `pinPrompt` | `true` | Keep your message pinned at the top while Claude's reply scrolls (v2.1.330 or later) |
| `escapeStopsClaude` | `true` | Stop Claude mid-turn with `Esc`; when off, click **Stop** (v2.1.330 or later) |
| `contextUsageThreshold` | `50` | Show the context indicator above this usage percentage (v2.1.330 or later) |
| `showFixActions` | `true` | Show **Fix with Claude Code** on editor errors, warnings and failed tests (v2.1.331 or later) |
| `continueAfterReload` | `true` | Continue the step a window reload interrupted (under an hour old, not open elsewhere) |

Shared configuration (permissions, hooks, MCP, env) belongs in `~/.claude/settings.json`, which the extension and the CLI both read ([[settings]]).

### Font and Command Palette additions

- The panel follows VS Code's chat font settings: `chat.fontSize` and `chat.fontFamily` (VS Code 1.104 or later) for conversation text and the prompt box, `chat.editor.fontSize` (v2.1.300 or later) for diffs, and `chat.editor.fontFamily` for code blocks and tool output.
- **Open in Side Bar** can prefill a new conversation: bind a key to `claude-vscode.sidebar.open` with `"args": { "prompt": "Review this file" }` (v2.1.330 or later).
- **Add Cell to Chat** puts a notebook cell, its output or error and an @-mention of the notebook in the prompt box; **Resolve Merge Conflicts** puts a conflict-resolution request there (both v2.1.331 or later).

### Launch from other tools

The extension registers `vscode://anthropic.claude-code/open`, with optional `prompt` (URL-encoded text prefilled but not sent) and `session` (a session ID to resume):

```bash
open "vscode://anthropic.claude-code/open?prompt=review%20my%20changes"   # xdg-open on Linux
```

`vscode://anthropic.claude-code/install-plugin?plugin=<name>&marketplace=<owner/repo>` opens the plugin dialog on a single plugin. Nothing installs until the user picks a scope.

### Extension vs CLI

| Feature | CLI | Extension |
|---|---|---|
| Commands and skills | All | Subset (type `/`) |
| MCP config, checkpoints | Yes | Yes |
| `!` Bash shortcut | Yes | No |

For CLI-only features, run `claude` in the integrated terminal. If you run `claude` in an external terminal, use `/ide` to connect it to VS Code.

### Trust, sign-in and plugins

- The extension asks for Claude Code trust before the first session in an untrusted folder; declining leaves the folder's settings and MCP servers unused. In an untrusted folder the extension is off, and the note says how to turn it on.
- Sign-in offers a Console sign-in that creates no API key, and a Claude apps gateway sign-in from the panel (v2.1.316 or later; type `/` and pick **Sign in to Cloud gateway**, or **Switch account**, then click **Cloud gateway** and check the gateway URL and fingerprint against what your administrator published). If the panel says `Login is managed by your organization and must be completed in the terminal.`, update the extension, or run `/login` in the CLI. A warning shows above the prompt box when both an auth token and an API key are set.
- Pasting a redirect URL finishes MCP server sign-in from the panel in SSH, WSL and container windows.
- Pasted text up to about 150 KB is attached; longer prompts stay in the box with a notice instead of being cut off.
- Chats start only in folders you trust, including your home folder. In a Windows worktree the extension uses the main checkout's trust, auto memory and MCP servers, so servers added in a worktree must be added again.
- The plugin manager asks **Disable for me** or **Disable for everyone** (or **Uninstall for everyone**, which keeps saved data) for plugins your project's shared `.claude/settings.json` turns on, and shows a short reason when a plugin failed to load. A plugin install link validates the plugin name (at most 100 ASCII characters) and a `marketplace` source (no local path, `http://` or credentials in an `https://` URL; pin a ref with `%23`); failures read `Invalid plugin installation URL`.
- `CLAUDE_CODE_DISABLE_CFC_PROMPT` also stops the extension adding Claude in Chrome instructions to messages; the browser tools stay available ([[chrome-and-computer-use]]).

### Third-party providers

Turn on **Disable Login Prompt**, then configure Bedrock, Agent Platform or Foundry in `~/.claude/settings.json` ([[cloud-providers]]). Features that need a claude.ai account are unavailable: plan usage bars, voice dictation and the Cloud tab.

### Uninstall

Uninstall from the Extensions view. Running `claude` in a VS Code terminal reinstalls the extension automatically. To prevent that:

- turn off **Auto-install IDE extension** in `/config`
- set `autoInstallIdeExtension` to `false`
- set `CLAUDE_CODE_IDE_SKIP_AUTO_INSTALL=1`

## JetBrains plugin

The plugin works with IntelliJ IDEA, PyCharm, WebStorm, GoLand and most other JetBrains IDEs.

1. Install the CLI. Without `claude` on PATH, the plugin shows "Cannot launch Claude Code".
2. Install the Claude Code plugin from the JetBrains Marketplace and restart the IDE.
3. Run `claude` in the IDE's integrated terminal, or `/ide` from an external terminal, which confirms with `Connected to IntelliJ IDEA.`; install the plugin yourself first. `claude --ide` connects at startup when exactly one valid IDE is available.

**Configuration**

- **Diff tool**: in `/config`, set **Diff tool** to `auto` for the IDE diff viewer or `terminal` to keep diffs in the terminal (setting `diffTool`). The entry appears only while Claude Code is connected to the IDE.
- **Plugin settings**: under **Settings → Tools → Claude Code [Beta]**, the **Claude command** field accepts a custom command such as `/usr/local/bin/claude` or `npx @anthropic-ai/claude-code`. On WSL, use `wsl -d Ubuntu -- bash -lic "claude"`.
- **Option+Enter (macOS)**: if the Option key is captured unexpectedly, turn off **Enable using Option+Enter for multi-line prompts** and clear **Use Option as Meta key** in **Settings > Tools > Terminal**; restart the terminal.
- **Esc key**: if it doesn't interrupt Claude, uncheck "Move focus to the editor with Escape" in terminal settings.
- **Remote Development**: install the plugin on the remote host, not the local client.
- **Diagnostics**: Claude calls `getDiagnostics` itself; nothing is requested automatically after edits.

**WSL2 "No available IDEs detected"**: NAT networking or Windows Firewall blocks the connection. Fixes:

- A firewall rule for your WSL subnet from an elevated PowerShell: `New-NetFirewallRule -DisplayName "Allow WSL2 Internal Traffic" -Direction Inbound -Protocol TCP -Action Allow -RemoteAddress 172.21.0.0/16 -LocalAddress 172.21.0.0/16`.
- On Windows 11 22H2 or later, set `networkingMode=mirrored` under `[wsl2]` in `.wslconfig`, then run `wsl --shutdown`.

## The built-in `ide` MCP server

The extension or plugin runs a local MCP server named `ide` that is hidden from `/mcp`. You need to know about it if a `PreToolUse` hook allowlists MCP tools ([[hooks]]).

**Auth and transport**

- Each activation writes a random token to `~/.claude/ide/<port>.lock`, or `$CLAUDE_CONFIG_DIR/ide/` when that variable is set.
- The CLI presents the token as the `X-Claude-Code-Ide-Authorization` header over unencrypted loopback `ws://`.
- VS Code binds `127.0.0.1` on a random port between 10000 and 65535. JetBrains uses an ephemeral port.
- JetBrains's **Accept connections from all network interfaces** setting is on by default on Windows, which makes the port reachable from your LAN, with traffic and token in cleartext. Turn it off and restart the IDE unless Claude Code can't reach it over loopback, as with WSL2's default NAT networking; on WSL2, switch to mirrored networking first.

**Context**: while connected, the current selection and active file path are attached to each prompt. The transcript shows this as `⧉ Selected N lines from <file>`. A `Read` deny rule for a path such as `.env` blocks both.

**Model-visible tools**

- `mcp__ide__getDiagnostics` (read-only) is available in both IDEs.
- `mcp__ide__executeCode` exists only in VS Code. It runs Python in the active Jupyter kernel by inserting a cell, and always asks **Execute** or **Cancel** in a Quick Pick, even when a hook allowlists the tool.

## Security

In auto-edit modes, Claude can modify IDE configuration files the IDE may execute, such as `settings.json` or `tasks.json`. With untrusted code, use Manual mode, and in VS Code enable Restricted Mode.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Spark icon missing | Open a file, run "Developer: Reload Window", disable conflicting AI extensions, and check workspace trust (no Restricted Mode) |
| `Cmd+Esc` does nothing on macOS Tahoe | Clear the Game Overlay shortcut under Keyboard Shortcuts → Game Controllers, or rebind `Claude Code: Focus Input` |
| `Not logged in · Please run /login` with no sign-in screen | Run "Developer: Reload Window" |
| JetBrains "command not found" | Check `claude --version` and set the Claude command path in plugin settings |
