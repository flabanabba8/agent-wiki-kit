---
title: Interface
type: reference
tldr: "Shortcuts, styles, status line, voice, a11y"
sources:
  - raw/docs/changelog-2.1.339-to-2.1.341.md
  - raw/docs/official/interactive-mode.md
  - raw/docs/official/keybindings.md
  - raw/docs/official/terminal-config.md
  - raw/docs/official/output-styles.md
  - raw/docs/official/statusline.md
  - raw/docs/official/voice-dictation.md
  - raw/docs/official/fullscreen.md
  - raw/docs/official/accessibility.md
  - raw/docs/official/commands.md
  - raw/docs/official/common-workflows.md
  - raw/docs/official/whats-new__2026-w14.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
related: ["[[slash-commands]]", "[[settings]]", "[[ide-integrations]]", "[[costs-and-usage]]", "[[claude-md-and-memory]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [keyboard-shortcuts, keybindings-json, output-style, status-line, screen-reader-mode]
---

# Interface

How to shape the Claude Code terminal UI. Commands are listed in [[slash-commands]]; settings scopes are in [[settings]].

## Feature lessons

`/powerup` opens quick interactive lessons that teach Claude Code features through animated demos in the terminal. It is the hands-on alternative to asking Claude about its own features.

## Everyday shortcuts

| Keys | Action |
|:--|:--|
| `Esc` | Interrupt Claude or close a dialog |
| `Esc` `Esc` | Clear the draft, or open rewind on an empty prompt (in vim mode, rewind opens from NORMAL mode) |
| `Shift+Tab` | Cycle permission modes |
| `Ctrl+C` / `Ctrl+D` | Interrupt or clear input / exit |
| `Ctrl+G` | Open the prompt in your text editor |
| `Ctrl+O` | Toggle the transcript viewer (full tool output, thinking) |
| `Ctrl+R` | Reverse-search prompt history |
| `Ctrl+B` | Send running Bash commands and agents to the background |
| `Ctrl+T` | Toggle Claude's task checklist |
| `Ctrl+V` (`Alt+V` on Windows) | Paste an image from the clipboard |
| `Ctrl+S` | Stash or restore the current prompt (restores shell mode for a stashed `!` command) |
| `Option+P` / `Alt+P` | Switch model |
| `Option+T` / `Alt+T` | Toggle extended thinking |
| `Option+O` / `Alt+O` | Toggle fast mode |
| `Ctrl+J`, or `\` then `Enter` | Newline without submitting |
| `Ctrl+L` | Redraw a garbled screen, keeping input and conversation |
| `Ctrl+Enter` or `Ctrl+X` `Ctrl+S` | Send queued messages now (`chat:sendNow`); see below |
| `Ctrl+X` `Ctrl+K` | Stop all running background subagents and turn off artifact auto-replies for the session; press twice within 3 seconds (`chat:killAgents`) |

**Send now.** Queued messages go out in the order typed, with your draft behind them. Shell commands, subagents, and other backgroundable work move to the background and Claude reads your messages in the same turn; if Claude is only writing, the turn is interrupted instead. In shell mode the key only queues. Terminals without extended keys deliver `Ctrl+Enter` as `Enter`, so `Ctrl+X Ctrl+S` works everywhere. Queued messages show in gray until Claude starts on them.

**Prompts and questions.** Permission prompts and questions wait while you have an unsent message: send it, clear it or stash it with `Ctrl+S` to answer. Text you paste, dictate or type in Japanese, Chinese or Korean at a permission prompt goes to your message. In Claude's multiple-choice questions, type on any option to answer in your own words; `Esc` moves what you typed to the prompt. Option previews and the "Chat about this" row are not shown in the terminal. Pressed twice, `Ctrl+C` and `Ctrl+D` cancel or exit at permission prompts, MCP server forms and `claude setup-token`. Key hints in dialogs are lower case, such as `enter to confirm`; update scripts that look for the old text.

**Cleared drafts.** After `Ctrl+C` clears the prompt, `Up` on the empty prompt brings the draft back (v2.1.288 or later); after you send something, `Up` steps back through the ten most recent cleared drafts of the session, with pasted text and images (v2.1.292 or later). In fullscreen, `Ctrl+R` opens a history search dialog (`Ctrl+S` cycles session, project and all projects); it also finds long pasted text by a word from it (v2.1.314 or later).

Readline editing works too: `Ctrl+A`/`Ctrl+E` for start and end of line, `Ctrl+W`/`Ctrl+U`/`Ctrl+K` for deleting, `Ctrl+Y` to paste back, and `Alt+B`/`Alt+F` to move by word. On macOS, Option shortcuts need the terminal's "Use Option as Meta Key" setting; in iTerm2, set the Option keys to "Esc+". `/focus` shows only your last prompt, a one-line tool summary, and the final response. `/color` tints the prompt bar for the session.

## Custom keybindings

Run `/keybindings` to create or open `~/.claude/keybindings.json`. Changes apply without a restart.

```json
{
  "$schema": "https://www.schemastore.org/claude-code-keybindings.json",
  "bindings": [
    { "context": "Chat", "bindings": { "ctrl+e": "chat:externalEditor", "ctrl+u": null } }
  ]
}
```

- **Contexts** scope where a binding applies: `Global`, `Chat`, `Autocomplete`, `Confirmation`, `PermissionPrompt`, `Transcript`, `HistorySearch`, `Task`, `ModelPicker`, `EffortSlider`, `DiffPanel`, `Scroll`, and others.
- **Actions** use `namespace:action`, such as `chat:submit`, `chat:newline`, `voice:pushToTalk`, or `modelPicker:thisSessionOnly`.
- **Keystrokes:**
  - Modifiers join with `+`: `ctrl`, `shift`, `alt`/`opt`/`meta`, and `cmd`. `cmd` only works in terminals that report Super.
  - Chords are space-separated, such as `ctrl+k ctrl+s`, and each key must follow within 3 seconds.
  - Key names are case-insensitive, so write `shift+k` for Shift and a letter.
- **Unbinding:** `null` removes a default. To reuse a chord prefix such as `ctrl+x` as a single key, unbind every chord on it.
- **Reserved:** `Ctrl+C`, `Ctrl+D`, `Ctrl+M`, `Ctrl+[`, `Ctrl+I`, `Ctrl+H`, and Caps Lock can't be rebound. `Ctrl+B` (tmux prefix), `Ctrl+A` (screen), and `Ctrl+Z` (suspend) may conflict with your terminal.
- **Dialogs** accept with `Enter` and cancel with `Esc`; `y`/`n` are not bound by default. Bind them to `confirm:yes`/`confirm:no` in the `Confirmation` context for letter answers.
- **Permission prompt chords:** in the `PermissionPrompt` context, `permissionPrompt:reportUnwanted` is `Ctrl+X R` or `Ctrl+X Ctrl+R` (v2.1.335 and v2.1.337 or later) and reports a prompt that shows the `report unwanted prompt` hint. `permissionPrompt:allowBlocked` (`Ctrl+X Y`) and `permissionPrompt:allowBlockedOnce` (`Ctrl+X O`) answer a `Blocked by auto mode` prompt (v2.1.345 or later). Rebind them in that context with Ctrl or Alt on the first key.
- **Text fields:** a bare letter, digit, or Space you bind still types into a dialog's text field (such as the `Other` answer); keys with Ctrl, Alt, or Cmd, and non-printing keys, still run their bindings.
- **Errors:** invalid entries produce warnings; start with `claude --debug` to see details.

**Vim mode** is set in `/config` → Editor mode, or with `"editorMode": "vim"`. Vim keys can't be remapped in the keybindings file, but `vimInsertModeRemaps` maps sequences such as `jj` to Escape. In INSERT mode, `Enter` still submits. NORMAL mode motions include `f`/`F`/`t`/`T{char}`, `%` to the matching bracket (v2.1.301 or later, also as `d%`/`c%`/`y%`) and `d0`/`c0`/`y0` (v2.1.281 or later). Typing your own answer to a question, `Esc` twice cancels it.

## Terminal fixes

| Problem | Fix |
|:--|:--|
| Shift+Enter submits | Works natively in Ghostty, Kitty, iTerm2, WezTerm, Warp, and Windows Terminal 1.25 or later. In VS Code, Cursor, Devin Desktop, older Alacritty, and Zed, run `/terminal-setup` once. In gnome-terminal, Windows Terminal before 1.25, and JetBrains terminals, use `Ctrl+J` |
| No alert when Claude finishes | Desktop notifications fire by default in Ghostty, Kitty, and iTerm2 (iTerm2 needs its alert settings on); Apple Terminal sends a silent bell only when its profile's audible bell is off. Over SSH from outside tmux, keep `preferredNotifChannel` at its default `"auto"` (before v2.1.326, set it to `iterm2`, `kitty` or `ghostty`). Elsewhere set `"preferredNotifChannel": "terminal_bell"` or add a Notification hook |
| Shift+Enter or notifications break in tmux | Add `set -g allow-passthrough on`, `set -s extended-keys on`, `set -as terminal-features 'xterm*:extkeys'` to `~/.tmux.conf`, then detach, reattach, and restart Claude Code. Before v2.1.326 or on tmux older than 3.3, also set `preferredNotifChannel` to your terminal's value |
| Backspace deletes a word on Windows | `CLAUDE_CODE_BS_AS_CTRL_BACKSPACE=0` |
| Flicker or jumping scrollback | Fullscreen rendering (below), or `CLAUDE_CODE_FORCE_SYNC_OUTPUT=1` if only the flicker bothers you |

Pastes over 800 characters or three lines collapse to a `[Pasted text #1 +120 lines]` placeholder but are sent in full. Invisible Unicode characters (tag characters, bidirectional controls, zero-width spaces) are stripped on Enter; if any were removed, that Enter sends nothing and the cleaned prompt returns for review. Prompts passed on the command line are cleaned and sent directly. Claude normally sees pasted text marked as pasted, and is told to follow instructions inside it only where your typed message asks; pastes can reach it unmarked, such as in your first session after an install. Recalled prompts resend collapsed pastes from `~/.claude/paste-cache/` until `cleanupPeriodDays` removes them. Pasted and attached images are saved where Claude can open them as files without a permission prompt.

A terminal that implements the OSC 7501 Program Status Protocol can show whether each interactive session is working, waiting or done (v2.1.295 or later; a background session reports status only while you are attached to it, v2.1.326 or later; not when `CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1`). Set `maxProseWidth` in settings to wrap Claude's prose at a set number of columns in wide terminals.

**Themes.** `/theme` offers auto (follows the terminal background), light and dark, colorblind-friendly `dark-daltonized` and `light-daltonized`, ANSI themes, and custom themes. Choose **New custom theme…** to create one; it is saved as `~/.claude/themes/<slug>.json` and selected as `custom:<slug>`.

## Output styles

An output style sets Claude's role, tone, and response format for every response in a session. It is an instruction, not a guarantee: project knowledge belongs in CLAUDE.md ([[claude-md-and-memory]]), and anything that must always happen belongs in a hook ([[hooks]]). The four non-default built-in styles keep Claude Code's engineering instructions and add their own.

| Style | Behavior |
|:--|:--|
| Default | No style instructions; the standard software-engineering system prompt |
| Proactive | Starts work immediately, assumes on routine decisions, and checks before deleting data or touching shared systems; your permission mode still gates actions |
| Concise | Leads with the result and skips narration and recaps; errors, security warnings, and requested detail stay full length |
| Explanatory | Adds short `Insight` blocks in the conversation explaining choices |
| Learning | Adds Insights, leaves `TODO(human)` pieces for you to write, and waits |

Switch with `/output-style concise` (no argument lists styles; also works in `-p` mode), `/config` → **Output style**, or the VS Code `/` menu; all save to `.claude/settings.local.json`. Or set `"outputStyle": "Explanatory"`: match the letter case of the style's name in that field. Set it in `~/.claude/settings.json` for a cross-project default. A change takes effect on your next message.

A custom style is a Markdown file in `~/.claude/output-styles`, `.claude/output-styles`, or a plugin's `output-styles/` directory:

```markdown
---
name: Diagrams first
description: Lead every explanation with a diagram
keep-coding-instructions: true
---
When explaining code or data flow, start with a Mermaid diagram, then explain in prose.
```

- **`keep-coding-instructions`** defaults to `false`, which drops Claude Code's engineering guidance (scoping, comments, verification). Set it to `true` when Claude is still writing code.
- **Plugin styles** can set `force-for-plugin` to apply automatically.
- **Scope:** styles apply to the main conversation and forks, not to other subagents.
- **Reloading:** style files are read at startup, so restart after editing one. All frontmatter fields are optional; a misspelled field is ignored, and unparseable YAML loads the style under its file name (`claude --debug` shows the error).

## Status line

The status line is a row above the footer, filled by any shell command. Claude Code pipes session JSON to the command on stdin and displays what it prints. Run `/statusline show model name and context percentage with a progress bar` to generate one, or configure it by hand:

```json
{ "statusLine": { "type": "command", "command": "~/.claude/statusline.sh", "padding": 2 } }
```

```bash
#!/bin/bash
input=$(cat)
MODEL=$(echo "$input" | jq -r '.model.display_name')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
echo "[$MODEL] ${PCT}% context"
```

- **Useful fields:**
  - Model and workspace: `model.display_name`, `workspace.current_dir`, `workspace.repo.name`
  - Context and cost: `context_window.used_percentage` (`total_input_tokens` as a percentage of the auto-compact window, or of `context_window_size` when auto-compact is off), `cost.total_cost_usd`
  - Limits: `rate_limits.five_hour.used_percentage`, `rate_limits.seven_day.used_percentage`
  - Session state: `effort.level`, `fast_mode`, `session_name`, `vim.mode`, `worktree.name`, `pr.number`, `transcript_path`
- **Updates:** the command runs at session start, after each assistant message, after `/compact`, and on permission-mode or vim changes. Runs are debounced by 300 ms. `refreshInterval` adds a timer, which helps for clocks or idle sessions.
- **Output:** multi-line output, ANSI colors, and OSC 8 links work. Read `COLUMNS` and `LINES` for the size, since calls such as `stty size` can fail. Keep a line at least four columns narrower than the terminal (`max_width=$((COLUMNS - 4))`, minus twice any `padding`) to avoid `…` cut-off, and count an emoji as two columns. A notification that doesn't fit beside the status line moves to a row below.
- **Cost:** it runs locally and uses no tokens. A custom status line hides some footer hints, such as `? for shortcuts`. Remove it with `/statusline delete`.

Cost-related fields are explained in [[costs-and-usage]].

## Voice dictation

`/voice` turns on speech-to-text for the prompt. Audio streams to Anthropic for transcription.

- **Requirements:** a claude.ai account (not API keys, Bedrock, Agent Platform, or Foundry) and a local microphone, so not SSH or cloud sessions. Transcription doesn't count toward `/usage` limits.
- **Modes:**
  - `/voice hold` (default): hold `Space` to talk and release to stop.
  - `/voice tap`: tap `Space` to start, tap again to send; transcripts of three words or more auto-submit. Recording also stops after 60 seconds with no recognized words or 10 minutes total (v2.1.332 or later); the words stay in the prompt unsent. Press `Enter` to send them, or tap `Space` with the cursor at the end to add more. In shell mode (`!`), the transcript is inserted and waits for `Enter` (v2.1.333 or later).
  - `/voice off` disables it.
- **Settings:** `"voice": { "enabled": true, "mode": "tap", "autoSubmit": true }`. The `language` setting picks the dictation language, falling back to English.
- **Space:** starts dictation only where it would type into the prompt, not in the transcript viewer or vim NORMAL mode.
- **Cancel:** `Esc` or `Ctrl+C` discards the recording and restores the prompt, without interrupting Claude or counting toward exit.
- **Agent view:** in hold mode, dictation also works in the dispatch input and peek-panel reply.
- **Rebinding:** bind `voice:pushToTalk` to a modifier combo such as `meta+k` to skip the hold warmup and dictate from anywhere.

The VS Code extension supports dictation too ([[ide-integrations]]).

## You should know

A built-in mod, off by default (v2.1.287 or later, direct Anthropic API connections only), has a tool-less side agent reread the conversation during longer tasks and show one short note above the prompt, such as a tradeoff Claude chose without flagging. Type the choice's digit into an empty prompt to answer. When you dismiss a note, it asks why only about one time in five. Enable it with `/plugin enable cc-plugin-you-should-know@builtin`, disable it the same way with `disable`. Its checks are background requests to your session's model and count toward usage; `CLAUDE_CODE_YOU_SHOULD_KNOW_DEBUG=1` shows them.

## Fullscreen rendering

Fullscreen is a flicker-free renderer on the terminal's alternate screen, with mouse support and flat memory in long conversations. It is in research preview. Switch with `/tui fullscreen` (it relaunches and saves the choice) and back with `/tui default` (`/tui classic` on v2.1.327 or later), or launch with `CLAUDE_CODE_NO_FLICKER=1 claude`.

- **Search:** use `Ctrl+O` for the transcript, then `/` to search or `[` to write it to scrollback.
- **Menus:** click an option to choose it (multi-select menus toggle and have a submit button); long lists get a draggable scrollbar with arrows (v2.1.281 and v2.1.286 or later). `Cmd`/`Ctrl` plus click opens URLs and file paths; clicking an underlined file path or tool-call file link shows the file beside the conversation (needs a git repository and a terminal at least 110 columns wide, other than VS Code's; v2.1.335 or later). `/scroll-speed` adjusts wheel speed. `/diff` opens a diff panel beside the conversation.
- **Agent view:** `←` opens it on the first press right after you empty the prompt or step through prompt history (v2.1.337+).
- **Selection:** in-app selection copies on mouse release. Hold `Shift` (`Option` in iTerm2, `Fn` in Terminal.app) for native selection.
- **Mouse:** `CLAUDE_CODE_DISABLE_MOUSE=1` turns off mouse capture entirely. `CLAUDE_CODE_DISABLE_MOUSE_CLICKS=1` keeps wheel scrolling but ignores clicks.

## Accessibility

Screen reader mode replaces boxes, animations, and redraws with labeled linear text.

- **Turning it on:** `claude --ax-screen-reader` for one session, `CLAUDE_AX_SCREEN_READER=1` for a shell, or `"axScreenReader": true` for every session. The flag beats the variable, which beats the setting.
- **What changes:**
  - Messages start with `you:`, `claude:`, `tool:`, `error:`, or `Permission Required:`.
  - Menus become numbered lists.
  - The bell rings when Claude finishes or needs an answer.
  - Turns carry OSC 133 markers, so jump-to-prompt keys work.
- **Project settings can't turn it on:** `axScreenReader` and `CLAUDE_AX_SCREEN_READER` in a project's settings files are ignored; start with `--ax-screen-reader`, the shell variable, or your user settings. `CLAUDE_AX_STARTUP_QUIET_MS` changes the 3-second wait after the startup confirmation line, and `CLAUDE_AX_PREPARK_MS` the cursor park time.
- **Other options:** `CLAUDE_CODE_ACCESSIBILITY=1` keeps a visible cursor for magnifiers, `prefersReducedMotion: true` calms animations, and `/theme` offers the daltonized themes.
