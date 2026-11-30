---
title: Change Log
updated: 2026-11-30
---

# Change Log

Append-only. Newest entry first. Older months move to `log-YYYY-MM.md`. Record what changed and why;
corrections belong here, never on the pages.

> Older entries: `wiki/log-2026-10.md`, `wiki/log-2026-09.md` (not indexed).

## 2026-11-30 - Parity with the source wiki

Automated export: 2 page(s) brought level with the source wiki's latest re-verification; the manifest lists the sources they cite.

## 2026-11-30 - weekly maintenance works its own queue

`scripts/work-queue.sh` re-verifies each queued page in a headless Claude Code session, and `weekly-maintenance.sh` merges its branch when the checks pass instead of leaving it for a person ([[harness]]).

## 2026-11-30 - Parity with the source wiki

Automated export: 55 page(s) brought level with the source wiki's latest re-verification; the manifest lists the sources they cite.

## 2026-11-30 - Parity with the source wiki; image and analysis worker skills removed

Brought 75 pages level with the source wiki's 2026-11-14 re-verification against the official docs snapshot, changelog 2.1.299 to 2.1.332 and the 2026-11-25 agentic research ingest (MCP 2026-07-28 spec, eval leakage, multi-agent and memory papers, security reports). New page: [[honcho]]. The manifest now lists 520 sources.

Removed the `disposable-vision`, `disposable-tasks` and `write-a-skill` skills with their installer, tests, setup flag and README sections; agents inspect and generate images directly. `refetch-docs.sh` no longer lets a bot-wall HTML page through (the guard was defeated by a pipefail SIGPIPE), and the OpenCode plugin keeps the health banner identical across requests.

