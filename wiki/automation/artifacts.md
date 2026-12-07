---
title: Artifacts in Claude Code
type: how-to
tldr: "Publish live, shareable pages from a session"
sources:
  - raw/docs/official/artifacts.md
  - raw/docs/official/commands.md
  - raw/docs/official/env-vars.md
  - raw/docs/official/whats-new__2026-w34.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.333-to-2.1.337.md
related: ["[[mcp]]", "[[permissions-and-modes]]", "[[enterprise-admin]]", "[[data-and-privacy]]", "[[settings]]"]
created: 2026-09-15
updated: 2026-12-07
confidence: high
last_verified: 2026-12-07
aliases: [claude-artifacts, publish-artifact, share-session-output, artifact-connectors, design-canvas]
valid_until: 2027-03-15
---

# Artifacts in Claude Code

An **artifact** is a live, interactive web page that Claude Code publishes from your session to a private URL on claude.ai. It updates in place as the session goes on, and you can share it from the page header.

Use one when terminal text is the wrong medium: an annotated PR walkthrough, a dashboard built from data the session pulled, design options side by side, an investigation timeline, a checklist that tracks a migration, or a status board fed by connectors. An artifact is **one self-contained page with no backend**. For a real internal tool, deploy on your own infrastructure.

## Create and update

Ask in plain language, or let Claude publish on its own when the output suits a page:

```text
Make an artifact that walks through this PR with the diff annotated inline.
Build a dashboard artifact of last week's deploy failures by service and keep it updated as you investigate.
```

Claude writes an HTML or Markdown file and publishes it, naming a one-word tab icon on a first publish. The Artifact tool also accepts `.docx` asset uploads; an uploaded asset file can be up to 32 MiB (v2.1.333+). Updates to an artifact that people outside your organization can see ask first even under an allow rule. Claude also picks the title and tab icon (ask for specific ones if you want). The artifact stays private until you share it.

A new artifact that Claude publishes in response to a prompt you type can go through without a permission prompt or classifier review (see [[permissions-and-modes]]). Outside `bypassPermissions` mode, the publish needs your approval (in auto mode, the classifier's review) in cases such as:
- the session is in plan mode (before the first publish of each artifact);
- the publish declares runtime capabilities (connector calls or file downloads);
- the artifact is shared publicly (at least once per conversation before changing it, and before each comment reply);
- the publish happens in a turn started by a session-scoped scheduled task rather than your prompt (first publish of each artifact);
- Claude publishes from a file it can't read without approval (Claude Code asks or refuses the file; an allow rule for `Artifact` doesn't count as approval), or in Manual / `acceptEdits` mode a small change to a file it can't edit unapproved. A prompt saying `Also makes 1 edit to that file on disk.` publishes first, then writes the change.

To read files outside the working directories without asking, add the folder with `--add-dir` or `/add-dir`. A one-step update is a small file change made as part of a publish; set `CLAUDE_CODE_ARTIFACT_PUBLISH_EDITS=0` (then relaunch) to turn it off. Scheduled and **Run now** routine runs save data to and republish an artifact you can edit without asking; public artifacts, first publishes and deletes still ask.

After publishing:
- Claude prints the URL and your browser opens to the page. Set `CLAUDE_CODE_ARTIFACT_AUTO_OPEN=0` to stop that, and press `Ctrl+]` to reopen the most recent artifact. For a prompt sent through Remote Control, no tab opens on the session machine until Claude publishes from a prompt you type at the terminal.
- Each publish becomes a **version**. Viewers with the page open see updates live.
- In a local session, a version published elsewhere doesn't start a turn; Claude learns of it from a later Artifact tool result.
- To update from a different session, give Claude the artifact URL or attach the artifact with `/artifacts`. Without one of those, a new session creates a new artifact.

`/artifacts` lists this session's artifacts first, then others you own and ones shared with you; the `⧉ name` or `⧉ N` pill under the prompt opens it. Press `o` to open, `c` to copy the link, `Enter` to open (if already attached) or attach to the current session, or `d` to permanently delete an artifact you own (not in a cloud session; the link stops working for everyone; the confirmation takes 1 or Enter to keep, 2 to delete, Esc to cancel). The list comes from your claude.ai account, so it works after `/clear`. If an editor publishes while Claude holds an older copy, Claude Code refuses the publish and Claude merges onto the newer version.

## Sharing

A new artifact is private. The gallery is at claude.ai/code/artifacts.

| Plan | Sharing options |
|---|---|
| Pro, Max, Ultra | Private until shared; no admin management applies |
| Team, Enterprise | Specific people, the whole organization (viewers sign in) or a folder you own or edit. Public links only after an Owner turns on **External sharing** |

- Ask Claude for a link to a specific tab or section; each is the artifact link plus an anchor such as `#overview`.
- By default, people you give access in the share dialog see each version but can't change the page. On Team and Enterprise, select **Editor** as someone's role so they can publish new versions by giving Claude the URL.
- Public viewers who are not signed in, or are outside your organization, see `Content is user-generated and unverified.` instead of your name.
- Claude reads claude.ai artifact links with the Artifact tool rather than WebFetch when that tool is available. Claude Code can save a shared page's full source to a local file, which Claude can open. When Claude reads one with WebFetch, WebFetch's own prompting rules apply.
- The Artifact tool can ask before reading an artifact in a cloud session with no network access, another organization's public artifact (asks even in auto mode; in `bypassPermissions` it can't read one you haven't approved in this conversation, and only while feature-flag fetching is on), when the owner or network setting can't be confirmed, and in plan mode for a colleague's artifact.

### Comments

Give people in your organization the **Commenter** role in the share dialog to let them comment (Claude Code v2.1.221 or later; v2.1.228 or later for auto-replies). Viewers with only a public link don't see or add comments; existing threads stay for you and editors. Claude reads comments when you give it the URL, or automatically when you send a comment with the **Send to Claude** checkbox selected or mention `@claude` in a thread, which activates that thread. Only people who can edit the artifact can send a comment to Claude. Claude can reply to or resolve only a thread you activated; replies from your session show as `Claude · via <your name>`. Before v2.1.326, reading or watching comments needs feature-flag fetching on.

After publishing, your session watches the artifact for comments you send to Claude. Whether Claude auto-replies depends on your permission mode: it replies on its own if posting needs no approval, waits for approval otherwise (`Comments are waiting on Artifact: <name>`), and pauses in plan mode. A comment another editor sends can also reach a session on your computer, and Claude can answer in that thread once you've sent your own comment there. A local session can watch up to 25 published artifacts at once. After 60 comments or activations from other editors per hour on one artifact, Claude skips their new comments until that hour's comments age out. `/tasks` lists watched artifacts under **System tasks**. To stop them:
- Press `Ctrl+C` once at an idle, empty prompt to pause all of them until your next message.
- Stop the task in `/tasks` to stop them for that artifact (republishing doesn't restart them; you can ask Claude to resume, but it can't always).
- Press `Ctrl+X Ctrl+K` twice within 3 seconds to stop them for the rest of the session.

If you see `Stopped watching Artifact: <name>` followed by `(idle)`, `(connection lost)` or `(made room for a newer watch)`, ask Claude to republish the artifact to restart the watch.

## Runtime capabilities

### Live data through MCP connectors

```text
Build a dashboard artifact of our open pull requests that pulls the live list through my GitHub connector when the page loads.
```

- Claude declares which claude.ai connectors the page may call. Local MCP servers configured in Claude Code don't qualify (see [[mcp]]).
- By default each call runs through the **viewer's** own connector account (if you turn on live sharing for a dashboard, the calls you share run through your account, so check what data it shows first): viewers approve access first, may see different data, and any actions they take use their own account.
- Pages fetch on load, can refresh on an interval, and cache responses in the browser.
- Connector calls need Claude Code v2.1.209 or later. A connector-backed page can be shared within the organization or publicly as plan and settings allow, but a viewer who opens a public link without signing in (or from outside the organization) sees it without live sections.
- Ask Claude to add a fallback message naming the required connector in each live section.
- If a live section stays empty, the viewer may not have connected the connector (Customize > Connectors), may have declined the prompt (reload to be asked again), the organization may have **Enable artifact connectors** turned off, or the page may call tool names the connector doesn't expose.

### File downloads

The viewer blocks downloads the page starts itself, including `data:`/`blob:` links. Ask for a control such as "Add a button that downloads this table as a CSV file" and Claude declares the downloads capability. Your account must have that capability.

## Design

- Claude looks for your project's design system before choosing its own palette, typography and layout. Record design tokens (colors, typography, spacing) where Claude can find them, such as the project's CLAUDE.md or a theme file. Your design system takes precedence over Claude's defaults, and your prompt takes precedence over both.
- Typefaces load from Google Fonts. Anything else is inlined as a `@font-face` data URI with fallback stacks.

### Templates, `/slides`, `/design`, `/whiteboard` and `/motion`

The artifact templates on your claude.ai account also work from Claude Code, such as Claude Design and Claude Docs; your account can include others such as Sheets, Whiteboards or Data (ask Claude to list the templates available to you). You need:
- a session where artifacts are available (see Availability below);
- on Team and Enterprise, the template turned on by an Owner under **Organization settings > Artifacts**, and on Enterprise with custom roles, a role that includes it;
- for the Docs and Sheets templates, the Claude Docs connector turned on;
- Claude Code v2.1.265 or later to start the Design template with `/design`.

Name a template or describe what you want ("write this plan up as a doc for the team"); Claude picks the template, fills it from your request and the session, and gives you the link, which opens that template's editor on claude.ai. Name a format such as `.csv` to get a file instead. `/slides [brief]` makes a Claude Slides deck (v2.1.265 or later; the command doesn't appear if the organization turns the Slides template off). `/whiteboard [brief]` makes a Claude Whiteboards artifact (v2.1.323 or later, template available). `/motion [brief]` makes a Claude Motion animation (v2.1.323 or later, Team or Enterprise, local Desktop-app sessions and Anthropic-hosted cloud sessions only). Claude Docs arrives as the `claude.ai Claude Docs` connector (listed in `/mcp`), so a request for a document for other people goes there instead of to an artifact page; name a format such as `.docx` to get a file.

To draft a design canvas:

Use `/design` to **mock up** a UI, a screen flow, a landing page or a poster instead of building a working page. Claude drafts the design as artboards laid out on one canvas and publishes that canvas as a Design artifact. The brief is the argument:

```text
/design a settings screen for a mobile banking app
```

Open the published artifact in a desktop browser to review the artboards. Select an element on an artboard and change it; edits save automatically. Each artboard exports as PNG or PDF. Then ask Claude to implement the artboard you picked.

`/design` needs Claude Code v2.1.265 or later and a session where artifacts are available (see Availability below), so it runs on the Anthropic API only and does not appear on Amazon Bedrock, Google Cloud's Agent Platform, Microsoft Foundry or Claude Platform on AWS.

### Sync a design system with `/design-sync`

To make designs use your real components, `/design-sync` publishes your repo's React design system to claude.ai as a Design System artifact, optionally named (`/design-sync Acme DS`). A first-time sync verifies every component and can take a few hours on a large repo. The new artifact is private until shared.
- The artifact's page is read-only after a sync: change the design system in code and run `/design-sync` again.
- Commit `.design-sync/artifact.json`, where Claude records the artifact's link, so teammates update the same artifact. On Team and Enterprise, make teammates editors so their syncs can publish.
- Publishing needs: v2.1.334 or later, or v2.1.329 or later with feature-flag fetching on (from v2.1.334 you can keep `DISABLE_TELEMETRY`, `DO_NOT_TRACK` or `CLAUDE_CODE_DISABLE_FEATURE_FLAGS` set; to publish with one set, leave `ANTHROPIC_BASE_URL` unset or pointing at `api.anthropic.com`); a local session where artifacts are available (cloud and `claude remote-control` sessions can't sync to an artifact); for a first artifact on Team and Enterprise, the **Design systems** setting (on by default on Team, off on Enterprise; custom roles need the **Design systems** capability); for an existing artifact, owner or editor access and no public link; and at most 4,080 published files and 256 MiB in total (up to two files per component, plus moved files on a first sync after a move from standalone; exclude components and commit the `.design-sync/config.json` change; before v2.1.334 a sync can stop at about 1,000 files). If a requirement is missing, the sync stops or uploads to standalone Claude Design at claude.ai/design instead, which closes by December 14, 2026. Fix it, start a new session and run `/design-sync` again.
- A repo that synced to standalone Claude Design moves via the "Move this design system to Claude now?" prompt; the sync can't be undone, so duplicate the artifact first if you need the current files.
- `/design-login` authorizes the standalone Claude Design access with your claude.ai account.

`/design-sync` needs claude.ai, so it isn't available on Bedrock, Google Cloud's Agent Platform, Foundry, Claude Platform on AWS or through a Claude apps gateway.

## Page constraints

| Constraint | Effect |
|---|---|
| External requests | Scripts only from cdnjs, unpkg.com, the Tailwind CDN, the jQuery CDN and some jsDelivr paths such as `/npm/`. Fonts only from Google Fonts. Fetch, XHR and WebSocket reach only the page's origin and the Google Fonts hosts. External images are blocked |
| No backend | The page is static and can't authenticate viewers |
| Single page | Relative links don't resolve. Use in-page anchors |
| File types | `.html`, `.htm` or `.md`, encoded as UTF-8 or UTF-16LE with a BOM; a file with `U+FFFD` is refused with line and column. Paths naming a network host are refused unread. Markdown renders as a styled document |
| Size | The rendered page must be 16 MiB or smaller. Large embedded images are the usual cause of failures |

Styled pages cost more output tokens than plain text. To keep costs down, prefer SVG or HTML/CSS diagrams to raster images, skip interactivity you don't need, and summarize large datasets.

## Availability

Every condition must hold, or Claude writes a local file or says it can't publish:
- **Plan:** Pro, Max, Ultra, Team (on by default) or Enterprise.
- **Authentication:** a claude.ai login via `/login` (Claude Tag sessions need no sign-in). API key, gateway token and cloud-provider sessions can't publish.
- **Provider:** the Anthropic API. Not Bedrock, Google Cloud's Agent Platform or Foundry.
- **Organization:** no CMEK, HIPAA or Zero Data Retention (see [[data-and-privacy]]).
- **Policy:** your organization's policy, loaded from `api.anthropic.com`, must load and allow artifacts. If a proxy or filter blocks it, Claude says why; Claude Code keeps retrying in the background.
- **Surface:** the Claude Code CLI, the desktop app (1.13576.0 or later), Claude Tag, or `claude remote-control` sessions you started yourself (v2.1.281 or later). Off by default in the Agent SDK, GitHub Action, MCP-server contexts, `-p` runs from your own terminal or scripts, and when `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` is set.

## Disable

| Where | How |
|---|---|
| `/config` | Turn the **Artifacts** row off (writes `"enableArtifact": false`) |
| A settings file | `"enableArtifact": false` (see [[settings]]). The deprecated `"disableArtifact": true` also disables. In project or local settings `false` is honored (v2.1.242 or later) but `true` doesn't turn artifacts back on |
| Environment | `CLAUDE_CODE_DISABLE_ARTIFACT=1` |
| Permission rule | `Artifact` in `permissions.deny` |

Once artifacts are off through `--settings`, the env var or managed settings, no other settings file can turn them back on. A `WebFetch(domain:claude.ai)` deny or ask rule applies to artifact reads; a `WebFetch` rule with no `domain:` doesn't.

## Organization admin

Owners manage these in claude.ai admin settings (see [[enterprise-admin]]):
- **Artifacts** toggle (Organization settings > Artifacts). Enterprise RBAC can scope it by role.
- **Enable artifact connectors** (Organization settings > Capabilities).
- **External sharing** for public links. Turning it off blocks existing public links.
- Retention periods for private and shared artifacts, on Enterprise plans (Organization settings > Data and privacy).
- Enterprise audit: the Compliance API Activity Feed (activity types containing `artifact`).
- On restricted networks, allowlist `*.claudeusercontent.com` alongside `claude.ai`. Optionally allow `fonts.googleapis.com`/`fonts.gstatic.com` (blocked fonts fall back) and the CDN hosts `cdnjs.cloudflare.com`, `cdn.jsdelivr.net`, `cdn.tailwindcss.com`, `code.jquery.com`, `unpkg.com` (a blocked library has no fallback). If you block them, use a fast rejection rather than a silent drop.
- Compliance API: `GET /v1/compliance/apps/code/artifacts`, `GET /v1/compliance/apps/code/artifacts/{artifact_id}/versions/{version_id}`, `DELETE /v1/compliance/apps/code/artifacts/{artifact_id}`.
