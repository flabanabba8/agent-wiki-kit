---
title: Claude in Slack and Claude Tag
type: how-to
tldr: "@Claude in Slack channels, two ways"
sources:
  - raw/docs/official/slack.md
  - raw/docs/official/platforms.md
  - raw/docs/official/commands.md
  - raw/docs/official/claude-code-on-the-web.md
  - raw/docs/official/cloud-environments.md
  - raw/docs/official/self-hosted-environments.md
  - raw/docs/official/feature-availability.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/claude-tag/overview.md
  - raw/docs/claude-tag/admins__setup-overview.md
  - raw/docs/claude-tag/admins__for-slack-admins.md
  - raw/docs/claude-tag/admins__add-connections.md
  - raw/docs/claude-tag/admins__attach-to-scope.md
  - raw/docs/claude-tag/admins__restrict-access.md
  - raw/docs/claude-tag/admins__customize.md
  - raw/docs/claude-tag/admins__set-spend-limit.md
  - raw/docs/claude-tag/admins__workspaces.md
  - raw/docs/claude-tag/admins__network-requirements.md
  - raw/docs/claude-tag/concepts__how-it-works.md
  - raw/docs/claude-tag/concepts__agent-identity.md
  - raw/docs/claude-tag/concepts__glossary.md
  - raw/docs/claude-tag/concepts__for-claude-code-users.md
  - raw/docs/claude-tag/users__getting-started.md
  - raw/docs/claude-tag/users__commands.md
  - raw/docs/claude-tag/users__when-claude-responds.md
  - raw/docs/claude-tag/users__memory.md
  - raw/docs/claude-tag/users__models.md
  - raw/docs/claude-tag/users__proactivity.md
  - raw/docs/changelog-2.1.283-to-2.1.296.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[claude-code-on-the-web]]", "[[claude-projects]]", "[[ci-cd-and-code-review]]", "[[channels]]", "[[enterprise-admin]]", "[[slash-commands]]"]
created: 2026-09-15
updated: 2026-12-10
confidence: high
last_verified: 2026-12-14
aliases: [claude-code-in-slack, claude-tag, slack-app-setup, at-claude-in-slack]
---

# Claude in Slack and Claude Tag

Claude Tag puts `@Claude` in your Slack channels as your organization's shared identity, with admin-configured access, and runs the work as cloud sessions ([[claude-code-on-the-web]]). The earlier per-user Claude Code in Slack is retired: in a workspace not connected to Claude Tag, `@Claude` replies that the workspace isn't set up for Claude Tag.

- **Team and Enterprise:** use Claude Tag, or set it up (below). To move a workspace off the earlier version, follow the Claude Tag migration guide.
- **Pro, Max and Ultra:** Claude Tag isn't available on individual plans. Start tasks in [[claude-projects]] if your account has them, or in [[claude-code-on-the-web]] cloud sessions.

Each scope chooses which generation replies: **New** (Claude Tag), **Legacy**, **Off**, or **Inherit**. The legacy bot is retired effective October 5, 2026 for connected workspaces: where a scope still selects Legacy, @Claude replies "The legacy Claude in Slack bot is retired..." and an Owner must turn on Claude Tag for the channel, workspace or organization default at claude.ai/admin-settings/claude-tag. Claude Tag is in public beta, and is unavailable on Pro, Max and Ultra and through third-party deployments.

## Set up Claude Tag

Prerequisites: a Team or Enterprise plan on Anthropic's first-party service; no Zero Data Retention or customer-managed encryption policy; Routines enabled (Admin settings → Capabilities → Remote sessions); the Owner role; a Slack workspace admin to install the app; and a funded usage balance on Team plans. If a service you connect filters by source IP, allowlist Anthropic's egress range `160.79.104.0/21` first — approvals can take days.

Setup runs at claude.ai/admin-settings/claude-tag in five saved steps:

1. **Pair the workspace.** A Slack admin installs the Claude app, runs `/invite @Claude`, then posts `@Claude connect` with no other text; Claude returns a pairing code that expires in 15 minutes for an Owner to redeem. A Grid admin gets both a `workspace_` and an `enterprise_` code — only the Grid-wide one covers DMs for users homed in other workspaces.
2. **Choose at least two tools.** Selecting them here doesn't connect them.
3. **Connect GitHub** through the Claude GitHub App, installed on a GitHub organization rather than a personal account, then grant repositories. Grants apply to every channel.
4. **Create an account per tool.** Give Claude its own mailbox, invite it to each tool with the narrowest role, and paste its API key, so its actions stay auditable and revocable.
5. **Launch.** Set the monthly spend limit — $500, $1,000, $2,500, $5,000, Unlimited, or a custom amount up to $1,000,000 — and turn Claude Tag on. Before launch, every mention gets "Claude is disabled in this channel."

Verify with `@Claude what can you access from this channel?` and one read-only request per tool.

## Scopes, bundles and per-channel configuration

An **Access bundle** is a named set of credentials, domain entries, repository grants, plugins and instructions. A **scope** is where one applies: **Default Slack access** (organization-wide), a workspace, or one channel. Bundles stack downward, so a channel resolves to the union of the default, its workspace and its own. Where two carry a credential for the same host the narrowest wins, with no fallback if it returns `401` or `403`; custom instructions concatenate instead, default first. A bundle on a public channel grants its access to anyone who can join, so keep elevated credentials in private-channel scopes. A bundle applies only in member-only channels unless an Owner's attach conditions extend it to channels with guests or Slack Connect channels.

Credentials never enter the sandbox: **Agent Proxy** injects one at the network boundary when a request matches that connection's allowed websites. Other hosts are reachable only through the bundle's **Domains** list or the environment's network level; Claude names a blocked host in the thread. The proxy carries HTTP and HTTPS only, so SSH and native database protocols cannot cross it. Web search is exempt, running on Anthropic's servers rather than in the sandbox.

Each scope's **Advanced** section holds the default model, the cloud environment, auto mode allow rules, the guest setting and the Claude Tag version. Sessions run in auto mode, where a permission checker reviews every action; an allow rule is one plain sentence pre-approving an action there, up to 50 rules of 1,024 characters. GitHub repositories can be granted at a read-only level, so Claude reads a repository from Slack but can't push or comment. On Enterprise plans, the Compliance API records (with Slack IDs) when Claude is first added to or used in a Slack channel. Credentials belong in connections, never in environment variables, since every session reads them. Sessions resolve an environment from channel, then workspace, then Default Slack access, then the organization default. Claude Tag sessions can run in self-hosted environments, where Access bundles don't apply and one runner serves sessions different people started.

**Allow Claude to work in channels with guests** takes **Restrict** (default), **Channel only** or **Allow**, or inherits. Under **Channel only** — also how Slack Connect channels run — Claude has no bundles, repositories, memory, skills or wider instructions, and only the channel's own apply, so treat those as visible to everyone there. A bundle's **attach conditions** let an Owner extend it to channels with guests and to Slack Connect channels rather than member-only ones. In a channel with guests Claude won't search the workspace or read other channels, and guests can't approve a permission request. **Blocked** and **auto-join channel patterns** steer it by name, 50 patterns each with `*` and `?` wildcards; blocked wins.

On Enterprise, an Owner names **channel managers** per channel, who set its default model, repositories, and the credentials and plugins in its own bundle without holding Owner. Members keep memory and, unless **Channel member edits** is **Block**, channel instructions from the **Configure** link in any reply footer.

## Use Claude Tag in Slack

Claude works only in channels it was added to, so `/invite @Claude` is a user's whole setup. A mention guarantees a reply; Claude also answers untagged messages it judges warrant one, and follows every reply in a thread it joined. Each thread binds to its own persistent session in an ephemeral sandbox that anyone in the channel can steer by replying, and a channel carries one more session for its top level. Threads show Slack's native Working indicator and Stop button. Results come back as a reply, a file or chart, a page kept current, or a hosted page; code work lands as a draft pull request from the Claude GitHub App linked to the thread.

Exact bang words after the mention run fixed actions instead of a turn: `!help`, `!configure`, `!restart`, `!status`, `!mute` and `!unmute` must stand alone, while `!fast` (with `!fast off` to switch back; it moves the thread to Opus if needed), `!feedback`, `!routines` and `!fork` accept text. A 👎 reaction mutes that thread, and per channel **Respond automatically** switches unprompted replies off.

**Routines** are standing work anyone sets up in plain language — a schedule, a channel watch, or a subscription to one pull request. They run with the channel's connections rather than the creator's, schedule in UTC, and outlast their creator leaving; asked in a thread, Claude lists that thread's own scheduled tasks. Members with the Claude Tag Admin permission can see, pause, resume and delete channels' scheduled tasks on the Activity page. **Memory** belongs to the channel: public channels share workspace memory, private channels read it but write only their own store, and anyone can correct it. Models are chosen in words, per thread or as the channel default, from the list the organization allows; each reply's footer names the model used, and a newly connected workspace follows the current default model.

Claude follows instructions others write in the conversation, so use it only where you trust the participants ([[channels]]). For a personal stream of work that Claude coordinates across parallel cloud sessions, see [[claude-projects]].

## Access, limits and billing

- **Claude Tag, per channel**: everyone in a channel gets the same access, and actions appear under the agent's service accounts in each tool's audit log. Channel work bills to the organization's usage balance under the spend limit plus any per-channel limit; reading a channel and deciding whether to reply isn't billed. A DM runs on the sender's own account and connectors, billed to their seat. Claude Tag sessions are listed, with transcripts, in the Compliance API on Enterprise (beta); the admin settings ask for confirmation before Claude Tag is turned off for the organization, the Network events tab of Activity filters by scope, and saving auto mode allow rules is refused if another admin changed them meanwhile. Owner toggles restrict who can invoke Claude — by role on Enterprise, to organization members on Team — and disable DMs.
- **Workspace level**: removing the app revokes access and deletes that workspace's Claude data; in Enterprise Grid, organization admins choose workspaces. A workspace pairs with one Claude organization at a time.

Claude Tag replaces local Claude Code configuration with admin settings: a session starts from a fresh sandbox, loads `CLAUDE.md` and `.claude/skills/` only after cloning a granted repository, ignores `.mcp.json` and repository hooks, and never reads your machine.

## Troubleshooting

| Symptom | Fix |
|---|---|
| "Claude is disabled in this channel" | Claude Tag was never launched, the scope's version is **Off**, or a blocked channel pattern matches |
| A Claude Tag channel's sessions fail immediately | The channel points at a personal cloud environment. An Owner shares one of their own environments other than Default from the environment selector, or recreates it as organization-shared on the **Cloud environments** admin page, then sets it as the default or on the scope ([[enterprise-admin]]) |
| Claude can't reach a host | Add it to the bundle's **Domains** tab or use a broader network level, then retry in a fresh thread |
| A new connection doesn't work in a running thread | Threads keep the skills, plugins and instructions they started with; start a new top-level thread |
| "This workspace isn't set up for Claude Tag yet" | The workspace isn't connected to Claude Tag; start with `@Claude connect` and the Claude Tag setup |

For review automation on the pull request, see [[ci-cd-and-code-review]].
