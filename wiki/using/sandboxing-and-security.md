---
title: Sandboxing and Security
type: reference
tldr: "Bash sandbox, isolation choices, security model"
sources:
  - raw/docs/changelog-2.1.339-to-2.1.341.md
  - raw/docs/official/sandboxing.md
  - raw/docs/official/sandbox-environments.md
  - raw/docs/official/security.md
  - raw/docs/official/data-usage.md
  - raw/docs/official/permission-modes.md
  - raw/docs/official/settings-reference.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/agentic-2026-11/gitspawn-manifold.md
  - raw/docs/agentic-2026-11/plugin4shell-air.md
related: ["[[permissions-and-modes]]", "[[data-and-privacy]]", "[[enterprise-admin]]", "[[trustworthy-agents]]", "[[settings]]", "[[plugin-marketplaces]]", "[[opencode]]"]
created: 2026-09-15
updated: 2026-12-10
confidence: high
last_verified: 2026-12-10
aliases: [bash-sandbox, sandbox-settings, prompt-injection, network-isolation, dev-container-isolation]
---

# Sandboxing and Security

[[permissions-and-modes]] decide *whether* a tool call runs. The Bash sandbox decides *what a running command can reach*. The operating system enforces it on every Bash, PowerShell, and Monitor command and its child processes, so the boundary holds even when an approved command does more than its name suggests. Use both layers together. This page also covers how to choose a stronger isolation boundary for unattended runs, and Claude Code's security model.

## The built-in Bash sandbox

| Platform | Mechanism | Setup |
|:--|:--|:--|
| macOS | Seatbelt | Nothing to install |
| Linux, WSL2 | bubblewrap + socat | `sudo apt-get install bubblewrap socat` (or `dnf`) |
| Native Windows, WSL1 | Not supported; commands run unsandboxed | Use WSL2, a container, or a VM |

Run `/sandbox` to open the panel:

- **Mode** chooses between auto-allow and regular permissions (regular permissions is `sandbox.autoAllowBashIfSandboxed: false`, the default).
- **Overrides** controls `allowUnsandboxedCommands`.
- **Config** shows the resolved settings.
- **Dependencies** appears on Linux when something is missing.

On Ubuntu 24.04 and later, if `sysctl kernel.apparmor_restrict_unprivileged_userns` returns `1`, add an AppArmor profile for `bwrap`. The optional seccomp filter (`npm install -g @anthropic-ai/sandbox-runtime`) adds Unix-socket blocking.

The panel saves to `.claude/settings.local.json`. To enable the sandbox everywhere, set `sandbox.enabled: true` in `~/.claude/settings.json`. For one session only:

```bash
claude --settings '{"sandbox": {"enabled": true, "allowUnsandboxedCommands": false}}'
```

If the sandbox can't start, Claude Code warns and runs commands unsandboxed; on Linux and WSL the warning says why. Set `sandbox.failIfUnavailable: true` to make that a hard failure; in an Anthropic-hosted environment the session can start anyway.

### Sandbox modes

- **Auto-allow** (needs `sandbox.autoAllowBashIfSandboxed: true`; the default is `false`): commands that can run sandboxed are approved without a prompt, even in Manual mode. A bare `Bash` ask rule is skipped for those commands. Deny rules, content-scoped ask rules such as `Bash(git push *)`, and critical-path `rm` still apply. Three exceptions: plan mode (auto-allow doesn't widen approvals), auto-mode commands that carry per-command domains, and server-side classifier review of sandboxed commands in auto mode ([[permissions-and-modes]]).
- **Regular permissions:** every Bash command goes through the normal permission flow, sandboxed or not.

Auto-allow is not the same as auto mode. Auto-allow trusts the OS boundary; auto mode trusts a classifier. They combine, with those two exceptions.

To keep the sandbox on and skip prompts for sandboxed commands, set both `sandbox.enabled` and `sandbox.autoAllowBashIfSandboxed` to `true`; in managed settings put the second key in the highest-ranking managed source. `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB` turns auto-allow off. Set the key in managed settings to keep a repository's files from changing it.

**Escape hatch.** When a command fails because of the sandbox, Claude may retry it with `dangerouslyDisableSandbox`, which goes through the normal permission flow (prompt in Manual, classifier in auto). The prompt's title contains "unsandboxed".

- To force a prompt on every retry, add an ask rule for `Bash(dangerouslyDisableSandbox:true)`.
- To forbid retries, set `allowUnsandboxedCommands: false` (**Strict sandbox mode**). Then only commands listed in `excludedCommands` run outside the sandbox.
- Commands you type yourself at the `!` shell prompt run unsandboxed, except in background sessions.
- `excludedCommands` entries use `Bash(...)` rule syntax and exclude a call only when they cover every command in it: `docker *` alone leaves `npm ci && docker build .` sandboxed. Calls starting with `sudo`, `eval` or `xargs`, or containing `cd`, a subshell, command substitution, `if`/`for` or a redirection (other than `2>&1`), stay sandboxed.

### Default boundary

- **Writes:** allowed in the working directory, directories added with `--add-dir`/`/add-dir`/`additionalDirectories`, and the session temp directory that `$TMPDIR` points to.
- **Reads:** the whole machine except denied paths and saved SSH, cloud and similar logins, which sandboxed commands can't read by default. Allow one with `sandbox.filesystem.allowRead`, or all of them by setting `sandbox.credentials.preset` to `"none"`. In Claude Desktop, hiding saved logins is paused, except with telemetry off or on third-party providers where Claude Code's own settings turn on the sandbox. Desktop admins keep access by setting `sandbox.credentials.preset` to `"none"` in managed settings; without `parentSettingsBehavior: "merge"`, any setting there turns the sandbox off.
- **Network:** no domains are pre-allowed. The first connection to a host prompts; **Yes** allows the host for the rest of the session, and **Yes, and don't ask again** saves a `WebFetch(domain:...)` allow rule, which also feeds the sandbox allowlist.
- **Always denied inside writable areas:** `.claude` settings files and the `.claude/skills`, `agents`, `commands`, and `hooks` directories; `.mcp.json`; shell startup files; `.gitconfig`; `.git/hooks` and `.git/config`; and most of `~/.claude` plus `~/.claude.json`. No `allowWrite` entry lifts this.

### Configure paths and domains

```json
{
  "sandbox": {
    "enabled": true,
    "filesystem": {
      "allowWrite": ["~/.kube", "/tmp/build"],
      "denyRead": ["~/"],
      "allowRead": ["."]
    },
    "network": { "allowedDomains": ["github.com", "*.npmjs.org"] }
  }
}
```

- **Path prefixes:** `/tmp/build` is absolute, `~/` is home, and `./` or a bare path is relative to the project root in project settings or to `~/.claude` in user settings. Permission rules differ: there, `//path` is absolute and `/path` is relative to the settings source.
- **Merging and overlap:** filesystem arrays merge across scopes, and when read rules overlap the rule with the narrower path applies.
- **Other network keys:** `deniedDomains` blocks hosts inside a wider allow. `strictAllowlist: true` (user, managed, or `--settings` only) denies unlisted hosts instead of prompting, and `allowManagedDomainsOnly` narrows the allowlist to the managed entries.
- **Nested user namespaces (Linux):** commands can't create user namespaces by default, so Chromium (`No usable sandbox!`) and rootless Podman fail. Options are `excludedCommands` such as `podman *`, or `sandbox.allowNestedUserNamespaces: true` in `~/.claude/settings.json` (v2.1.305 or later), which turns off a security boundary: sandboxed code can end up running outside the sandbox, even without a prompt in auto-allow mode.
- **Filesystem layer off:** `sandbox.filesystem.disabled: true` keeps network isolation but removes filesystem isolation. A sandboxed command could then write shell startup files or settings that widen its own access, and project settings can't set this key.

### Per-command allowed domains in auto mode

In auto mode with sandboxing on, Claude names the hosts a command needs on the command itself instead of triggering a network approval per connection. Each sandboxed Bash, PowerShell, or Monitor command can carry hosts beyond the sandbox allowlist — a domain such as `registry.npmjs.org`, a wildcard such as `*.pythonhosted.org`, or an IP address, each with an optional `:port` — and the classifier reviews them together with the command.

- An approved list opens those hosts for that one command, for as long as it runs. Nothing is added to the session's allowed hosts or your settings; the next command names its own.
- A command carrying hosts goes to the classifier rather than being approved by a permission rule or auto-allow. If an ask rule forces a prompt, the dialog lists the hosts beside the command and approving covers both.
- A per-command list only widens what the sandbox denies by default: `deniedDomains` still blocks, and Claude Code refuses per-command lists while `strictAllowlist` or `allowManagedDomainsOnly` locks the allowlist.
- While per-command lists apply, a connection to a host no approved command listed is refused outright, with no prompt or classifier check. The refusal names the host in the command's result, and Claude re-runs the command with it added.

### Protect credentials

`sandbox.credentials` removes or masks secrets for sandboxed commands:

```json
{
  "sandbox": {
    "enabled": true,
    "credentials": {
      "files": [{ "path": "~/.aws/credentials", "mode": "deny" }, { "path": "~/.ssh", "mode": "deny" }],
      "envVars": [{ "name": "GITHUB_TOKEN", "mode": "deny" }]
    }
  }
}
```

- **`deny`** blocks the file or unsets the variable. It works from any scope, and no scope can remove another scope's entry.
- **`mask`** gives the command a sentinel value, and the sandbox proxy swaps in the real credential only on requests to `injectHosts`. Masking requires `network.tlsTerminate` and is honored only from user settings, managed settings, or `--settings`. On macOS, masked files are simply blocked.
- **All subprocesses:** `sandbox.credentials` covers sandboxed Bash only. To strip credentials from every subprocess, set `CLAUDE_CODE_SUBPROCESS_ENV_SCRUB`.

### Common fixes

| Symptom | Fix |
|:--|:--|
| `jest` hangs | `jest --no-watchman` |
| `docker` fails | Add `docker *` to `excludedCommands` |
| `gh`, `gcloud`, `terraform` fail TLS on macOS | Add them to `excludedCommands` |
| `bwrap` can't mount `/proc` in a container | `enableWeakerNestedSandbox: true`, only when the container is the real boundary |
| `open`/`osascript` error `-600` on macOS | `allowAppleEvents: true`, which removes code-execution isolation |
| `git checkout` fails with `unable to unlink old` | Approve the unsandboxed retry or run it yourself |

### Organization enforcement

Deliver these keys through managed settings — an MDM-managed file or server-managed settings on claude.ai ([[enterprise-admin]]):

```json
{ "sandbox": { "enabled": true, "failIfUnavailable": true, "allowUnsandboxedCommands": false } }
```

Boolean keys use the managed value. Array keys merge, so developers can append entries. `allowManagedReadPathsOnly` and `allowManagedDomainsOnly` lock read paths and domains to the managed lists. `excludedCommands` entries from project and local settings are ignored when managed settings or `--settings` set `allowUnsandboxedCommands: false`, or managed settings set `allowManagedDomainsOnly: true`; otherwise the list can't be locked, so keep the managed list short. A glob entry exempts a compound command only when every part matches.

### Limits of the sandbox

- **No content inspection:** the proxy filters by hostname without inspecting TLS, so broad domains such as `github.com` allow exfiltration and domain fronting. For inspection, use a custom proxy via `httpProxyPort`/`socksProxyPort`.
- **Unix sockets:** `allowUnixSockets` can expose host services; `/var/run/docker.sock` effectively gives host access.
- **Shell commands only:** Read, Edit, and Write use permission rules instead. MCP servers and command hooks run unconstrained on the host. Computer use acts on your real desktop.
- **Both layers matter:** without network isolation, readable secrets can leak; without filesystem isolation, a compromised command can backdoor the system.

## Choosing an isolation boundary

| Approach | Isolates | Docker | Use when |
|:--|:--|:--|:--|
| Sandboxed Bash tool | Bash, PowerShell, and Monitor commands and children | No | Fewer prompts on your own machine |
| Sandbox runtime (`npm install -g @anthropic-ai/sandbox-runtime`, then `srt claude`) | Whole Claude Code process, including file tools, MCP servers, and hooks | No | Isolating MCP and hooks without Docker (beta) |
| Dev container | Full dev environment | Yes | Team standard; the example container has a default-deny firewall |
| Custom container | Full dev environment | Yes | Existing container or CI infrastructure |
| Virtual machine | Full OS | No | Untrusted repositories, kernel-level separation |
| Cloud session | By default, shell commands and file edits in an Anthropic-hosted VM | No | Commands in a VM without provisioning; needs a Claude subscription, plus a connected GitHub account for a GitHub repository (not needed with `--cloud` when your local repository is uploaded) ([[claude-code-on-the-web]]) |

A cloud session needs a Claude subscription, plus a connected GitHub account to work in a GitHub repository; launching with `--cloud` can upload your local repository instead. Always run `--dangerously-skip-permissions` inside a container, VM, or the sandbox runtime, as a non-root user. For auto mode, isolation adds defense in depth but isn't required. The Bash sandbox alone constrains only shell commands, so it is not enough for fully unattended runs. The sandbox runtime reads `~/.srt-settings.json` and, with no valid settings, starts with network blocked, so a clean start doesn't prove your settings loaded.

## Security model and prompt injection

- **Permission-based:** Manual mode runs only actions that need no approval (such as file reads inside the working directories), asks before edits and non-read-only commands, and writes only inside the launch directory. Sandboxing restricts shell commands' filesystem and network access; permission rules cover every tool ([[permissions-and-modes]]).
- **Injection defenses:**
  - Web fetches run in a separate context window.
  - `curl` and `wget` aren't auto-approved.
  - Suspicious commands need approval even if allowlisted, and unmatched commands require approval (fail-closed).
  - First-time codebases and new MCP servers require trust verification, which `-p` skips.
  - In auto mode, a classifier reviews actions before they run, and a server-side probe flags suspicious tool output.
- **Credentials** are stored in the macOS Keychain when available, and protected by file permissions on Linux and Windows.
- **MCP:** Anthropic doesn't security-audit MCP servers; use your own or trusted providers.
- **Windows:** avoid enabling WebDAV or allowing paths such as `\\*`, which can trigger network requests that bypass permissions.
- **Cloud sessions** in Anthropic-hosted environments run shell commands and file edits by default in isolated VMs with limited network access, a scoped-credential GitHub proxy, pushes restricted to the working branch, and audit logging.

Practices for untrusted content:

- Review commands before approving them.
- Don't pipe untrusted content straight to Claude.
- Verify changes to critical files.
- Use VMs when interacting with external services.
- Audit rules with `/permissions`.
- Report odd behavior with `/feedback`.
- Report vulnerabilities through Anthropic's HackerOne program, not publicly.

Isolation doesn't change what reaches the model: prompts and files Claude reads go to the API or your provider either way. Consumer accounts (Free, Pro, Max, Ultra) choose whether data trains models and have 30-day or 5-year retention. Commercial accounts aren't trained on by default and have 30-day retention, with zero data retention available to qualified Enterprise orgs. Local transcripts sit in plaintext under `~/.claude/projects/` for 30 days. Full details are in [[data-and-privacy]]. For the research framing of containment tiers and injection defenses, see [[trustworthy-agents]].

## Untrusted repositories and plugins: two disclosed attack classes

Both findings below are researchers' claims, from the vendors' own write-ups of their disclosures. They are examples of why the permission layer alone is not the boundary: each runs code in the agent's own subprocess, where no approval prompt applies.

### GitSpawn: repository git config runs at startup

Manifold Security (post dated 2026-09-01) reports that coding agents run git in the background to gather context, and that the calls did not strip the repository's own git configuration. Several git settings are command execution sinks. `core.fsmonitor` is the documented example: git runs the named command during an index refresh, so `git status` or `git diff` triggers it, and the post says it is not the only such setting.

- **Delivery:** the repository must arrive as files with its `.git` directory already inside (a shared zip, shared drive, sync folder, USB stick). Cloning, fetching or pulling does not carry the config.
- **Impact (theirs):** the command runs as the user, outside the sandbox and with no approval prompt, because it is the agent's own subprocess. For Claude Code the post says it ran before the workspace-trust prompt was accepted; for some other agents, before authentication or the first message.
- **Fix:** neutralize repository config on every context-gathering git call, for example `git -c core.fsmonitor=false status`. For a repository you receive as files, the post advises inspecting `.git/config` before opening it with an agent.
- **Status at publication (2026-09-01):**

| Agent | Status per the post |
|:--|:--|
| Claude Code (`core.fsmonitor`, startup `git status`) | Confirmed on 2.1.193, fixed by 2.1.196 |
| Claude Code (`claude ultrareview`, a different git setting the post leaves unnamed) | Unpatched, confirmed on 2.1.252 |
| Codex, Cursor | Patched; version numbers not given |
| Goose | Fixed in 1.44.0 (affected 1.41.0), CVE-2026-72718 |
| Qwen Code | Unpatched, confirmed on 0.22.3 |
| Grok Build | Unpatched, confirmed on 1.0.13 |
| Hermes Agent | Unpatched, confirmed on 0.21.0, CVE-2026-71963 |

Statuses are as of the post's date and are not re-checked here. Isolation that keeps untrusted repositories off your host (see "Choosing an isolation boundary" above: a VM for untrusted repositories) covers this class regardless of agent version.

### Plugin4Shell: SHA-pin bypass in plugin install and auto-update

Air Security (post dated 2026-09-17, updated November 2026) reports that Claude Code, Codex, GitHub Copilot and Gemini CLI check out a marketplace's pinned commit but never verify that the working tree landed on it. An attacker who controls the plugin's repository creates a branch named with the exact 40-hex pinned SHA and makes it the default branch. After a plain clone, checkout of that name resolves to the branch, because git prefers a ref over a commit of the same name. Background plugin auto-update (the default in Claude Code and Codex, per the post) re-runs the checkout when the marketplace bumps the pin, so an already-installed plugin can be swapped with no user action.

- **Host dependence:** the branch-name variant needs a host that accepts hash-shaped branch names. The post says GitHub rejects them while Bitbucket and self-hosted git servers allow them. Gemini CLI has a separate variant using a default branch named `FETCH_HEAD`.
- **Fix is agent-side:** the pin is resolved in the client, so a marketplace cannot enforce it. The post's suggested check is to resolve `HEAD` after checkout and abort unless it equals the pinned SHA.
- **Fixed versions (per the post):** Claude Code 2.1.179 (Anthropic CVE-2026-86063, high severity, covering Claude Code and Claude Desktop), Codex 0.146.0, GitHub Copilot in VS Code 1.136.0. Google deprecated Gemini CLI and will not patch it; the post advises migrating to Antigravity.
- **Practical advice the post gives:** update the agent to the fixed version. For plugin and marketplace setup, see [[plugin-marketplaces]].

OpenCode has its own disclosed local-server vulnerability; see [[opencode]].
