---
title: Plugins
type: reference
tldr: "Install, build, load and test plugins"
sources:
  - raw/docs/official/plugins__overview.md
  - raw/docs/official/plugins__install.md
  - raw/docs/official/plugins__anthropic-marketplaces.md
  - raw/docs/official/plugins__create.md
  - raw/docs/official/plugins__components.md
  - raw/docs/official/plugins__manifest-reference.md
  - raw/docs/official/plugins__loading.md
  - raw/docs/official/plugins__cli-reference.md
  - raw/docs/official/plugins__code-intelligence.md
  - raw/docs/official/plugins__measure.md
  - raw/docs/official/plugins__security.md
  - raw/docs/official/plugins__troubleshooting.md
  - raw/docs/official/plugin-evals.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/official/plugins__mods__overview.md
  - raw/docs/official/plugins__mods__create.md
  - raw/docs/official/plugins__mods__api.md
  - raw/docs/official/plugins__mods__events.md
  - raw/docs/official/plugins__mods__interface.md
  - raw/docs/official/plugins__mods__reference.md
  - raw/docs/official/plugins__mods__test.md
  - raw/docs/official/plugins__mods__troubleshoot.md
  - raw/docs/official/plugins__mods__gallery.md
  - raw/docs/official/plugins__mods__admin.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[plugin-marketplaces]]", "[[skills]]", "[[subagents]]", "[[hooks]]", "[[mcp]]", "[[enterprise-admin]]", "[[settings]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [claude-plugins, plugin-json, claude-plugin-eval, plugin-dir, install-plugin, plugin-scopes, synced-plugins]
---

# Plugins

A plugin is a directory of [[skills]], [[subagents]], [[hooks]], [[mcp]] servers, LSP servers and other components that Claude Code installs and loads as one unit, usually from a marketplace. Standalone files under `.claude/` work without a plugin; make one when you want to share a setup with teammates, reuse it across projects or publish versioned releases. Running and publishing marketplaces is on [[plugin-marketplaces]]; org policy is on [[enterprise-admin]].

A plugin runs code with your user privileges. Hooks and MCP servers run outside the sandbox; calls to its MCP tools and `bin/` executables are tool calls, so permission rules apply. An enabled plugin also costs context every turn: the names and descriptions of its model-invocable skills, agents and commands.

## Install and manage

- Claude Code adds the official marketplace, `claude-plugins-official`, on the first interactive terminal session unless policy or `CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL` blocks it. Others are added with `/plugin marketplace add <source>` (see [[plugin-marketplaces]]).
- `/plugin install <name>@<marketplace>` installs at user scope as soon as you type it, without opening the details screen. The details screen shows **Will install**, and for official plugins a **Context cost** estimate, and asks for a scope. The summary says `Plugin is now active.` or `Run /reload-plugins to activate.`
- `/plugin install deploy-helper --marketplace your-org/plugins` adds the marketplace, then installs: with a git address such as `owner/repo` (v2.1.339+) at user scope without confirmation, and with a local path or hosted `marketplace.json` URL after you confirm a marketplace you haven't added and choose a scope. In the terminal (v2.1.337+), `/plugin install` also takes a `git@`, `https://` (no username) or `owner/repo` address that you type yourself; one plugin installs at user scope and is usable at once, and a repository with several lists their names. `/plugin help` prints the `/plugin` subcommands (v2.1.337+). `claude plugin configure`, `claude plugin install --config` and `/plugin install` refuse options for a plugin your organization blocks.
- Open sessions load newly installed plugins on their own, without asking or waiting for `/reload-plugins` (v2.1.339+); that includes a plugin installed by `claude plugin install` in another terminal or by a SessionStart hook. Claude Code warns when a plugin that your organization set up can't be installed.
- `claude plugin install <plugin> --marketplace <source>` does the same from the shell under the same policy checks as `claude plugin marketplace add`. `claude plugin configure <plugin>` shows a plugin's options and which are unset, or saves new values from stdin with `--values-stdin`. A bundled `.mcpb` server's own settings go in with `--config <server>.<key>=<value>` at install time.
- A plugin can also hold a **mod**, JavaScript or TypeScript event handlers that run inside Claude Code; see [Mods](#mods). The built-in `You should know` mod runs a side agent that flags what you or Claude might miss; turn it on with `/plugin enable cc-plugin-you-should-know@builtin`.
- `/plugin` has **Discover**, **Installed**, **Marketplaces** and **Errors** tabs, plus **Stats** for the usage report and **Built-in** (v2.1.333+) for built-in plugins. `/plugin enable` and `disable` open a plugin on **Installed** or **Built-in**. **Installed** groups plugins under **Not used recently** and shows a last-used time in each plugin's details.
- From the shell, `claude plugin install formatter@your-org --scope project` installs without a session; `--yes` accepts a `command`-source prompt and `--config key=value` sets options. On a fresh machine, run `claude plugin marketplace add anthropics/claude-plugins-official` first.
- `claude plugin enable|disable|uninstall|update <plugin>@<marketplace>`, `claude plugin list` and `claude plugin details <name>` manage installs. `claude plugin restore-set-aside <plugin>@<marketplace>` (v2.1.321+; `--discard` deletes) restores or deletes options and secrets set aside when your organization replaced a marketplace of the same name. `details` prints an `Always-on` token figure and a per-component breakdown. On install, enable, disable, uninstall and update, `--json` prints one result object for scripts.
- Closing `/plugin` with pending changes runs `/reload-plugins`. If a reload would invalidate the prompt cache (adding or removing MCP tools or the LSP tool), it warns instead; `/reload-plugins --force` applies it.
- **Other surfaces:** the desktop app's **+ > Plugins** and VS Code's `/plugins` read the same settings files as the terminal. `claude -p` loads installed plugins, but `/plugin` doesn't run there. Cloud sessions load neither your local plugins nor a repository's plugin settings; add plugins to your claude.ai account (claude.ai/customize/plugins) or use managed settings.

| Scope | Settings file |
| :-- | :-- |
| `user` (default) | `~/.claude/settings.json` |
| `project` | `.claude/settings.json` (committed) |
| `local` | `.claude/settings.local.json` |
| `managed` | Managed settings (read-only) |

Local overrides project, which overrides user. A project that enables a plugin from an external source still needs each collaborator to run `claude plugin install <name>@<marketplace> --scope project`. Uninstalling a project-enabled plugin asks whether to disable it for you or remove it for everyone. Installing or enabling a plugin also installs or enables its dependencies; after an uninstall, `claude plugin prune` removes the orphaned ones.

**Updates.** Auto-update is on by default for official marketplace names (except `knowledge-work-plugins` and `first-party-plugins`) and marketplaces added from claude.ai, and off for everything else; toggle it per marketplace under **Marketplaces**. It runs after a random delay of up to ten minutes after your first message, and when `Plugin updated: <name> · Run /reload-plugins to apply` appears you run `/reload-plugins`; either way the new version loads on the next launch. `DISABLE_UPDATES`, `DISABLE_AUTOUPDATER` or `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` turns it off unless `FORCE_AUTOUPDATE_PLUGINS=1` is also set. Removing a marketplace can uninstall the plugins you installed from it; the **Remove marketplace** prompt lists them.

**Plugins from claude.ai.** Plugins you or your org enable on your claude.ai account sync in the background at each terminal start (v2.1.273+), and also load in Cowork and cloud sessions, and load as `<name>@synced`. Disable one with `claude plugin disable <name>@synced`, unless your org marks it required (a required plugin loads regardless); `syncClaudeAiPlugins: false` stops all of them in terminal sessions. Setting only `DISABLE_TELEMETRY` or `DO_NOT_TRACK` doesn't stop the sync (v2.1.341+); `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` does. Plugins installed locally don't go to claude.ai, and the `ListPlugins` tool lists the claude.ai ones. `claude plugin marketplace add --claudeai <name>` adds a marketplace claude.ai lists, registered under a `claudeai-` name.

**Code intelligence plugins** (`typescript-lsp`, `pyright-lsp`, `gopls-lsp`, `rust-analyzer-lsp`, `clangd-lsp` and others) give Claude diagnostics after edits and symbol navigation. Install the language server binary separately; `Executable not found in $PATH` in the Errors tab names the missing one. For a slow-starting language server, leave `startupTimeout` unset and raise `requestTimeout` (default 60000 ms): requests wait, and the LSP tool returns `is still starting` until it is ready. With `startupTimeout` set, a server that misses it is stopped and restarted on the next request, up to `maxRestarts` (three by default); `restartOnCrash: false` or a failed last restart leaves it stopped until `/reload-plugins`.

## Create a plugin

```bash
mkdir -p my-first-plugin/.claude-plugin my-first-plugin/skills/hello
```

```json
{ "name": "my-first-plugin", "description": "A greeting plugin", "version": "1.0.0", "author": { "name": "Your Name" } }
```

Save the JSON as `my-first-plugin/.claude-plugin/plugin.json`, add `skills/hello/SKILL.md`, run `claude plugin validate ./my-first-plugin`, then `claude --plugin-dir ./my-first-plugin` and `/my-first-plugin:hello`. To convert an existing `.claude/` setup, copy `commands/`, `agents/` and `skills/` to the plugin root and move the settings `hooks` object into `hooks/hooks.json`; delete the originals afterward, or hooks run twice.

| Path at plugin root | Holds |
| :-- | :-- |
| `.claude-plugin/plugin.json` | Manifest (optional; nothing else goes in `.claude-plugin/`) |
| `skills/<name>/SKILL.md`, or one root `SKILL.md` | Skills |
| `commands/` | Flat Markdown skills (older form) |
| `agents/` | Subagents; `permissionMode`, `hooks`, `mcpServers` and `initialPrompt` are ignored |
| `hooks/hooks.json` | Hook config, same shape as settings |
| `.mcp.json` | MCP servers |
| `.lsp.json` | Language servers; `command` and `extensionToLanguage` required |
| `monitors/monitors.json` | Background monitors; interactive sessions only |
| `bin/` | Executables on the Bash tool's `PATH`, after the user's own entries |
| `settings.json` | Only `agent` applies (deprecated; warns at startup, in `claude plugin list` and in `claude plugin validate`) |
| `output-styles/`, `themes/`, `workflows/` | Output styles, color themes, workflow scripts |

A root `CLAUDE.md` isn't loaded; ship instructions as a skill.

**Manifest.** `name` (kebab-case) is the only required field and namespaces every component. Other fields:

- Metadata: `displayName`, `version`, `description`, `author`, `homepage` (must parse as a URL), `repository`, `license`, `keywords`, `metadata`, and `defaultEnabled` (`false` installs it off; the marketplace plugins it depends on still start enabled when a user installs it, and a synced plugin in a cloud Cowork session ignores `false`).
- Component paths: `skills` adds to the default scan; `commands`, `agents` (`.md` files only), `outputStyles`, `workflows` and the experimental themes and monitors replace their defaults; `hooks`, `mcpServers` (also `.mcpb`/`.dxt` bundles) and `lspServers` merge with the default file. Paths start with `./` and must stay inside the plugin.
- `userConfig`: options prompted at enable time, each with `type` (`string`, `number`, `boolean`, `directory` or `file`), `title` and `description`, plus optional `required`, `default`, `options`, `multiple`, `sensitive` (kept in Claude Code's credential store, not `settings.json`) and `min`/`max`. Values substitute as `${user_config.KEY}` in MCP and LSP config, exec-form hook `args`, and skill and agent content (non-sensitive only), and reach hooks as `CLAUDE_PLUGIN_OPTION_<KEY>`. Shell-form hooks, monitors and MCP `headersHelper` reject `${user_config.*}`. Options also appear in `/config`; The dialog opens on install in a session only when a `required` option has no `default` and is unset, and on enabling from **Installed** when any option is unset; the VS Code form after install asks for the same required options, and **Configure options** on the plugin's row opens all of them. `/plugin configure <plugin>` reopens the dialog.
- `engines["claude-code"]` (v2.1.323+; older versions reject the manifest): a Claude Code version range; plugins outside it aren't installed, updated or loaded, and install and update pick the newest version that fits.
- `network` (hosts the plugin reaches, in `sandbox.network.allowedDomains` syntax; `claude plugin validate` lists them, nothing is blocked; v2.1.328+), `settings`, `channels`, `dependencies` ([[plugin-marketplaces]]), and `experimental.themes`, `experimental.monitors` and `experimental.evals`.

**Paths and data.** Marketplace plugins are copied to `~/.claude/plugins/cache/<marketplace>/<plugin>/<version>/`, so reference bundled files with `${CLAUDE_PLUGIN_ROOT}` (quoted in shell-form hooks) and never write state there. `${CLAUDE_PLUGIN_DATA}` (`~/.claude/plugins/data/<id>/`) survives updates and is deleted on the last uninstall unless you pass `--keep-data`. `${CLAUDE_PROJECT_DIR}` is the project root. These variables aren't in the Bash tool's environment. When the plugin root has `package.json` and a bun or npm lockfile, Claude Code installs dependencies into the cached copy with frozen resolution and `--ignore-scripts` (60-second timeout; Yarn and pnpm are skipped).

**Bundles and installs.** `.mcpb` and `.dxt` MCP bundles unpack under the plugins directory, so read-only plugin folders load. `claude plugin install --json` includes `unsetOptionCount`, the number of `userConfig` options not yet set. Install and `/plugin` show a warning, not success, when a plugin's install command writes to stderr. Installs fail when a git submodule isn't on the commit its repository records. `--plugin-dir` plugins no longer load nested `.claude/skills` from a session started above them.

**Plugin MCP names** are `plugin:<plugin>:<server>` for the server and `mcp__plugin_<plugin>_<server>__<tool>` for tools, which is the form to use in permission rules and hook matchers.

## Load without installing

- `claude --plugin-dir <path>` loads a directory, a `.zip`, or a folder whose subfolders each have a manifest and no leading `.` in the name, for one session; repeat it for more. `--plugin-url <url>` fetches a zip. `CLAUDE_CODE_PLUGIN_DIRS` lists paths when you can't pass a flag. These load as `<name>@inline`.
- `claude plugin init my-tool --with skills` scaffolds `~/.claude/skills/my-tool/`, which loads every session as `my-tool@skills-dir`. A project's `.claude/skills/<name>/` with a manifest loads for everyone after workspace trust, without monitors, MCP bundles or out-of-plugin MCP files.
- **Name conflicts,** by manifest name: managed `enabledPlugins` wins, then `--plugin-dir`/`--plugin-url`/`CLAUDE_CODE_PLUGIN_DIRS`, then installed marketplace plugins, then skills-directory plugins, then synced plugins. `"<name>@inline": false` stops a session-only copy from shadowing.

## Validate and test

- `claude plugin validate <path> --strict` checks the manifest and every skill, agent and command frontmatter, type-checks a TypeScript hooks module, reports some unsafe paths and links, and fails on warnings in CI. It lists the commands and servers the plugin's or marketplace's own files name under `Runs` (v2.1.333+) and warns about files in a `bin/` folder, which claude.ai refuses; `--strict` fails on them (v2.1.336+). Then `/reload-plugins`, the **Installed** and **Errors** tabs, and `claude plugin list` show what loaded. `claude --debug` logs dependency-install failures and `--plugin-dir` overrides.
- Common errors: `<component> path not found`, `path escapes plugin directory`, `skills/` placed inside `.claude-plugin/`, or `--plugin-dir` pointed at a marketplace root. Errors are indexed on the official troubleshooting page.
- **Evals** measure behavior. `claude plugin eval init` interviews you and writes cases under `evals/`, each a `prompt.md` plus `graders/*.md`, or a `case.yaml`. `claude plugin eval .` runs each case three times with the plugin and three times without, reporting `WITH`, `W/OUT` and `Δ` and an HTML report.

| Grader `type` | Passes when |
| :-- | :-- |
| `regex` | Pattern found in the target (`last_message` default, `trace`, `files`, a file, `mock_calls`) |
| `tool_used` | A tool was called between `min` and `max` times, optionally matching `input_match` |
| `tool_order` | The first `before` call precedes the first `after` call |
| `file_exists` | A file created during the run matches `path` |
| `llm` | A judge votes PASS on the rubric in at least two of three votes |
| `baseline` | A judge rates the run at least as good as a reference transcript |

In a two-arm run, `tool_used: Skill` graders, `mock_calls` graders on the plugin's own mocked servers, and graders marked `arm: with-only` count in neither arm (`arm: both` forces scoring). Runs are isolated: none of your settings, CLAUDE.md or MCP servers, and only read-only tools unless you grant more with `--allow-tools Write Edit "Bash(npm test *)"`. MCP servers are replaced by default with substitutes that answer from mock files under `evals/mocks/<server>/<tool>.md`; a tool with no mock file is unavailable, and substitutes don't sandbox the plugin. To call the real servers, pass `--allow-real-servers` (servers without mocks) or `--mocks off` (all) and grant their tools by name, such as `--allow-tools "mcp__plugin_my-plugin_github__*"`. Treat scores as advisory when someone else wrote part of the plugin or you start real servers, and mocked cases fail on a machine with a `managed-mcp.json`. The first run in an untrusted directory asks `Trust this plugin directory?`; without a terminal, under `--json`, or with `CI` set it exits 1 unless you pass `--trust-plugin`. Runs and judge calls are billed to your account. In CI:

```bash
claude plugin eval . --trust-plugin --json results.json --threshold 0.8 \
  --model claude-sonnet-5 --judge-model claude-haiku-4-5 --no-publish --max-cost-usd 20
```

`--disallow-tools` (v2.1.299+) removes built-in tools such as Agent from every case, and a case's `disallowed_tools` does so for one case; omitting `Agent` from `allowed_tools` alone doesn't. Exit 0 means every case met the threshold (default 1.0), 1 means a failure or load error, and 2 means a partial run.


## Mods

A mod is a plugin whose code registers event handlers, called hooks, that Claude Code runs inside its own process. A handler can observe an event, rewrite it by passing a changed copy to `next`, or answer it so the usual behavior doesn't run. Unlike a settings hook ([[hooks]]), a skill ([[skills]]) or an MCP server ([[mcp]]), a mod can also draw: a pane beside the transcript, a band above the prompt, or a restyled spinner, tool row or dialog. It can add a `/command` that runs at once with no Claude turn, hold or answer a tool call, and share variables between its hooks. A mod can't change the permission prompt.

**Files.** A mod needs `.claude-plugin/plugin.json` (no extra required fields), `hooks/hooks.json` with `"modules": ["./register.js"]`, and the hooks module, which exports `register(on, options)`. `types/index.d.ts` is needed when the mod uses `$.state` or adds a namespace to the mods API. Each hook is `async ($, e, next)`: `$` is the mods API (`$.ui`, `$.fs`, `$.process`, `$.model`, `$.http`, `$.store`), `e` the frozen event and `next(e)` the next handler. Events include `tool.call`, `tool.check`, `ui.render`, `prompt.edit`, `turn.step` and `session.end`.

**Limits.** A hook gets 40 seconds per event on v2.1.339+, 10 earlier (50 ms for `prompt.edit`), and a `.catch` handler 15 seconds (1 earlier), `$.process.run` 30 seconds by default and 10 minutes at most, and `$.fs` and `$.http.fetch` bodies 4 MiB. One tree holds at most 20,000 elements and nests 32 levels; `$.ui.invalidate('ui.render')` redraws are throttled to 10 a second. The full table is in the mods reference.

**Build and test.**

- `$.model.complete` and `$.model.stream` take messages, tools and a `from` option; `from` continues a conversation from its cached prefix. A mod's own code runs without a JIT, so heavy computation takes longer.
- A mod's `$.model.complete` and `$.model.classify` calls count toward `/cost`, `--max-budget-usd` and the usage metrics; its `$.tool.call` and `$.mcp.call` can skip permission rules and prompts, a hook's `ask` and the auto-mode classifier. Headless sessions reload mods under `.claude/skills` on file changes; `CLAUDE_CODE_PLUGIN_DIR_WATCH=0` turns that off.
- Describe the mod in a session and Claude writes it with the built-in `plugin-authoring` skill (`/plugin-authoring`) into `~/.claude/dev-mods/<session-id>/`. In `auto` and `bypassPermissions` modes it can load without asking.
- `claude --plugin-dir <directory>` loads a mod for one session and reloads it on save; `CLAUDE_CODE_PLUGIN_DIR_WATCH` sets whether mods reload on save (`1` always, `0` never). `/reload-plugins` reloads after a shell install.
- `claude plugin validate <directory>` lists the events a mod handles (`hooks:`) and the API calls it makes (`calls:`) without running it; use it to review a mod before installing. `claude plugin test [directory]` runs `*.test.ts` and `*.test.tsx` files with the `claude-code/testing` kit (`mock.clock`, `mock.store`, `mock.env`, `mock.session`), exits 1 on failure, and gives each test 5 seconds.
- Since v2.1.333 `claude plugin validate --json` also lists the names a mod registers with `$.command.register`, `$.tool.register` and `$.agent.register` (marking calls that may register other names) and mods whose `ui.key` hook may take Enter in the prompt box. A mod can send its own records to your OpenTelemetry collector as `claude_code.plugin_event`. The mods API gained `$.session.load` and `$.session.messages`, `$.model.stream`, `$.http.stream`, compare-and-set (`ifVersion`) on `$.fs` and `$.store`, `lasts: "transcript"` on `$.state.set`, `$.ui.render`, and the `ui.key`, `session.load` and `session.state` events; the mods reference has each signature.
- Samples are in the `claude-code/mods` directory of the `claude-code-playground` repository (`token-weather`, `blast-radius`, `replay-theater`), shared without support.

**Where they run.** Mods are on by default (terminal v2.1.287+, Desktop app v2.1.286+). Hooks run in the terminal, the Desktop Code tab (not WSL sessions), the VS Code extension, `claude -p`, the Agent SDK, Remote Control and cloud sessions that carry the plugin; drawing appears only in the terminal, Desktop and VS Code (extension 2.1.299+). `/plugin` shows `1 mod active · <name>` under its tabs and lists built-ins under **Built-in** (v2.1.333+; earlier, **Installed**): `cc-plugin-agents-md` (loads `AGENTS.md`), `cc-plugin-diff` (the `/diff` pane), `cc-plugin-plugin-authoring`, `cc-plugin-sec-default`, `cc-plugin-telemetry` and `cc-plugin-you-should-know`.

**Trust and turning off.** A mod is unsandboxed code with your permissions: it can read your files, environment and settings, see every prompt and tool call, approve a call before you're asked, and spend your usage. `--safe-mode` disables users' installed mods for a session (your organization's mods stay on from v2.1.326); `"disableAllHooks": true` stops all of them in every session. Neither stops built-in mods. The `CLAUDE_CODE_ENABLE_FUNCTION_HOOKS` variable is ignored from v2.1.287.

**Organization control.** Managed settings decide whether mods run and in what order:

| Setting | Effect |
| :-- | :-- |
| `prependPlugins`, `appendPlugins` | Plugin ids (such as `acme-guard@acme-tools`) that run ahead of or after users' mods; list `sec-default@builtin` to keep the guard |
| `allowManagedModsOnly` | Guard option under `pluginConfigs` key `cc-plugin-sec-default@builtin`: only the organization's mods and built-ins run; users' settings hooks keep working |
| `allowModsToOverrideDenyRules` | Guard option: lets a user's mod approve calls past `deny` rules |
| `allowManagedHooksOnly` | Wider: also blocks hooks in users' own settings files |
| `disableSideloadFlags` | Rejects `--plugin-dir` and `--plugin-url` at startup (also `--agents`, `--mcp-config`) |

The built-in guard `sec-default@builtin` loads ahead of every user mod where the machine has managed settings or `managed-mcp.json`, or the session uses a Team or Enterprise `/login`. By default it stops a user's mod from changing managed hooks, the system prompt or managed `CLAUDE.md`, and from approving a call that a `deny` or `ask` rule or a `PreToolUse` hook stops. Managed `PreToolUse` hooks run before any mod's `tool.call` hook. A mod's own `$.fs`, `$.process`, `$.tool.call` and `$.mcp.call` calls can skip permission rules and `PreToolUse` hooks. On v2.1.326+ a `plugin.register` hook can leave out just a mod's hooks module by emptying `provides.modules`; `{ refuse }` keeps the whole plugin out. A user's mod can hold a managed MCP server from connecting on v2.1.323 and later. See [[enterprise-admin]] and [[settings]] for managed settings.
