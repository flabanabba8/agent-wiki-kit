---
title: Hot Cache
updated: 2026-12-14
---

# Hot Cache

Recent decisions, fixes and gotchas. Read this first in a new session, then `index.md`.

## Wiki State

- **79 pages**: start (3), using (9), extending (7), automation (7), surfaces (7), deployment (6), reference (7), sdk-and-api (8), research (14), ecosystem (9), project (2)
- **~177K words**, 1,506 wikilinks (76 unique), 547 raw files
- Sources are not in the repo: run `./scripts/sources.py fetch` to rebuild `raw/` from the manifest.

## Compressed Observations (newest first)

✅ 2026-12-14 Parity with source wiki: 53 page(s) updated by the automated export
✅ 2026-12-07 Parity with source wiki: 54 page(s) updated by the automated export
✅ 2026-11-30 Parity with source wiki: 2 page(s) updated by the automated export
🔧 2026-11-30 Weekly job re-verifies queued pages itself (work-queue.sh) and merges when checks pass
✅ 2026-11-30 Parity with source wiki: 55 page(s) updated by the automated export
✅ 2026-11-30 Parity with source wiki: 75 pages re-verified to 2.1.332, honcho page, 520 sources
🔧 2026-11-30 Removed disposable-vision/tasks and write-a-skill; refetch HTML guard and OpenCode banner fixed
💡 2026-10-29 Ponytail mandatory for coding in every harness; bundled 5.3.3; evidence on coding-principles
✅ 2026-10-28 Research: folded subagents, MemComposer, evidence audits, training comparisons and review loops
✅ 2026-10-28 CLM/SCR research parity; source evidence only, no context-runtime implementation imported
📝 2026-10-11 Queue marks survive weeks; wiki map in CLAUDE.md; log archive; near-duplicate lint
🔧 2026-10-11 Changelog 2.1.283-296 ingested into 20 pages; Sonnet/Haiku 5.5 and auto-by-default now current
✅ 2026-10-11 Parity with source wiki: 64 pages merged, Opus 5.5, changelog to 2.1.282, plugin docs split
✅ 2026-10-09 Disposable image workers, cached inspections, independent review and safe user-level installer
💡 2026-10-09 Worker briefs name scope, inputs and completion evidence; discovery is not a behavior test

✅ 2026-09-19 51 pages re-verified against refetched docs; manifest records the new snapshot
📝 2026-09-19 New page [[claude-projects]]: Claude coordinates parallel cloud-session threads (Pro/Max beta)
🔧 2026-09-19 Claude Code reads AGENTS.md when no CLAUDE.md exists; with both it reads CLAUDE.md only
🔧 2026-09-19 Auto mode defaults to server-side review; CLAUDE_CODE_AUTO_MODE_SERVER=0 opts out
💡 2026-09-19 The docs now say cloud sessions; [[claude-code-on-the-web]] keeps its slug as an alias target
⚠️ 2026-09-19 claude.ai skills and plugins sync into terminal sessions; syncClaudeAiSkills/Plugins opt out
⚠️ 2026-09-19 Writer agents can die on API timeouts: have them save page by page, then resume the rest
💡 2026-09-18 .claude/ is the source of truth; run scripts/agents/sync.py after changing agents or MCP
💡 2026-09-18 tldr, section heading and aliases repeat in every mem0 chunk: cheapest retrieval lever
⚠️ 2026-09-18 Skill frontmatter must be strict YAML: OpenCode silently drops a skill Claude tolerates
⚠️ 2026-09-18 Codex edits arrive as patch text in tool_input.command, with no file path field
⚠️ 2026-09-18 Hermes keeps MCP, plugins and trust per user: run scripts/agents/hermes/setup.sh
⚠️ 2026-09-18 Word counts include table pipes: a 3-column row costs 4 words before content
⚠️ 2026-09-18 Some docs sites serve a JS shell to every browser; append .md to the path for the source
⚠️ 2026-09-18 `claude -p` without `--bare` runs a repo's hooks and .mcp.json with no trust prompt