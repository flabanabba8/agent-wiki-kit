---
title: "Coding Principles: Karpathy and Ponytail"
type: research
tldr: "Minimal complete changes; measured tradeoffs"
sources:
  - raw/articles/ponytail-research-2026-10-29/jetbrains-2026-07-28.txt
  - raw/articles/ponytail-research-2026-10-29/author-agentic-2026-10-07.md
  - raw/articles/ponytail-research-2026-10-29/skillbench-trending.md
  - raw/articles/ponytail-research-2026-10-29/academic-screening.md
  - raw/articles/karpathy-coding-pitfalls.md
  - raw/docs/agentic-2026-11/arxiv-2611.05094.md
related: ["[[claude-md-and-memory]]", "[[prompting-and-workflows]]", "[[plugins]]", "[[skills]]", "[[subagents]]", "[[agent-evals]]"]
created: 2026-09-15
updated: 2026-11-25
confidence: medium
last_verified: 2026-11-25
aliases: [karpathy-guidelines, andrej-karpathy-skills, llm-coding-pitfalls, surgical-changes, ponytail, coding-minimalism, minimal-diff]
---

# Coding Principles: Karpathy and Ponytail

`andrej-karpathy-skills` is a third-party, MIT-licensed guideline set by forrestchang (the fetched repo URL is under multica-ai). It turns Andrej Karpathy's observations about LLM coding pitfalls into four principles, shipped as one `CLAUDE.md` file or as a Claude Code plugin. The principles are community guidance, not Anthropic documentation.

## The problems it targets

Karpathy's post, as quoted in the repo:

> "The models make wrong assumptions on your behalf and just run along with them without checking. They don't manage their confusion, don't seek clarifications, don't surface inconsistencies, don't present tradeoffs, don't push back when they should."

> "They really like to overcomplicate code and APIs, bloat abstractions, don't clean up dead code... implement a bloated construction over 1000 lines when 100 would do."

> "They still sometimes change/remove comments and code they don't sufficiently understand as side effects, even if orthogonal to the task."

## The four principles

| Principle | Rule | Addresses |
|---|---|---|
| Think Before Coding | Don't assume. Don't hide confusion. Surface tradeoffs. | Wrong assumptions, hidden confusion, missing tradeoffs |
| Simplicity First | Minimum code that solves the problem. Nothing speculative. | Overcomplication, bloated abstractions |
| Surgical Changes | Touch only what you must. Clean up only your own mess. | Orthogonal edits, touching code you shouldn't |
| Goal-Driven Execution | Define success criteria. Loop until verified. | Weak or missing verification |

### 1. Think Before Coding

- State assumptions explicitly. If uncertain, ask instead of guessing.
- When a request is ambiguous, present the possible interpretations instead of silently picking one.
- Push back when a simpler approach exists.
- When confused, stop, name what's unclear, and ask.

The repo's example: for "make the search faster," lay out the three meanings (response time, throughput, perceived speed) with effort estimates, then ask which one matters.

### 2. Simplicity First

- No features beyond what was asked.
- No abstractions for single-use code.
- No unrequested "flexibility" or configurability.
- No error handling for impossible scenarios.
- If 200 lines could be 50, rewrite it.

**The test:** would a senior engineer call this overcomplicated? The repo's example replaces a strategy-pattern class hierarchy for a single discount calculation with one function.

### 3. Surgical Changes

- Don't "improve" adjacent code, comments or formatting.
- Don't refactor things that aren't broken.
- Match the existing style, even if you'd do it differently.
- Mention unrelated dead code instead of deleting it.
- Remove imports, variables and functions that *your* change made unused. Leave pre-existing dead code unless asked.

**The test:** every changed line should trace directly to the user's request.

### 4. Goal-Driven Execution

Turn imperative tasks into verifiable goals:

| Instead of... | Transform to... |
|---|---|
| "Add validation" | "Write tests for invalid inputs, then make them pass" |
| "Fix the bug" | "Write a test that reproduces it, then make it pass" |
| "Refactor X" | "Ensure tests pass before and after" |

For multi-step work, state a short plan where each step has a check:

```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Karpathy's key insight, as quoted: "LLMs are exceptionally good at looping until they meet specific goals... Don't tell it what to do, give it success criteria and watch it go."

## Install

As a Claude Code plugin (the repo's recommended option), from inside Claude Code:

```
/plugin marketplace add forrestchang/andrej-karpathy-skills
/plugin install andrej-karpathy-skills@karpathy-skills
```

Or as a per-project `CLAUDE.md`:

```bash
# new project
curl -o CLAUDE.md https://raw.githubusercontent.com/forrestchang/andrej-karpathy-skills/main/CLAUDE.md
# existing project (append)
echo "" >> CLAUDE.md
curl https://raw.githubusercontent.com/forrestchang/andrej-karpathy-skills/main/CLAUDE.md >> CLAUDE.md
```

The guidelines are meant to be merged with project-specific rules. The repo also ships a Cursor rule file.

## How to tell it's working

- Diffs contain only the requested changes.
- Fewer rewrites caused by overcomplication.
- Clarifying questions come *before* implementation, not after mistakes.
- Clean, minimal PRs with no drive-by refactoring.

## Tradeoff

The guidelines favor caution over speed. For trivial tasks such as typo fixes or obvious one-liners, the author says to use judgment. The repo's framing of the failure mode: the overcomplicated examples "aren't obviously wrong"; the problem is *timing*, "adding complexity before it's needed."

## Ponytail: mandatory preference and measured scope

**Ponytail** is Dietrich Gebert's MIT-licensed coding skill: understand the full change,
reuse existing code and platform facilities, then write the smallest complete solution.
It retains security, validation, accessibility and necessary checks. Both this project
and its public kit bundle the pinned core skill; root instructions make it mandatory
for coding in every harness. This is the user's preference based on local experiments,
not a universal performance theorem. The executable instruction is
[the bundled skill](../../.claude/skills/ponytail/SKILL.md).

| Evidence | Reported finding | Limit |
|---|---|---|
| JetBrains professional A/B, July 2026 | 80 paired tasks; 10.3% lower median cost; observed 15% less written code | v4.8.4, one Claude setup. Code reduction was not statistically conclusive; quality equivalence was not established. |
| Author's October benchmark | 39 tasks, five runs per arm; 53% less code, 26% lower cost | First-party, Claude-only; shell disabled. Hidden execution checks cover 18 tasks; not a live-debugging/rewrite study. |
| Soarr01 community benchmark | Higher cost with unchanged oracle results | Small task set, system injection, model not pinned in its summary. |

Installation alone does not prove activation. JetBrains observed no autonomous activation
in ten skill-only sessions; its tested treatment explicitly injected the rules. Project
instructions carry the core policy directly, with full skill loading required. That is
an instruction contract, not proof that every runtime/model obeys it.

Related academic abstracts support mixed conclusions: SkillsBench studies curated
skills generally; Evaluating AGENTS.md finds generic repository context can add cost;
SlopCodeBench reports quality guidance improves starting structure without eliminating
later degradation. These are abstract-level screenings, not direct Ponytail tests.
There is no verified result here showing fewer corrective rewrites, eliminated doom
loops, or the same benefit on Gemma, Ornith and CyberTiel. A paired evaluation must
measure completed-task correctness, actual test/fix cycles, churn and total latency/cost,
not only lines of code, with skill activation and runtime settings recorded.

## Gated spec-driven workflow: a small self-run study

Spec-driven development has the agent work from specifications, plans and task lists instead of the chat transcript. *A Gated Spec-Driven Workflow* (arXiv 2611.05094) studies one such workflow for Claude Code; the findings are reported by the authors from the abstract and are not independent. The authors ran every project themselves: nine features across seven projects (a Fortran solver, Python programs, books and the paper itself).

The workflow: the user approves each stage before the next starts; a reviewer subagent checks each artifact against a fixed, stage-specific defect list; an executor subagent may only touch files listed in its task; after each block of tasks the orchestrator runs a file-inventory check for undeclared changes. Almost every control is an instruction followed by the same model it constrains. For the subagent mechanism see [[subagents]].

Reported results:

- Five of nine features finished with every planned task done; 288 of 581 planned tasks were completed block by block.
- The executor left one undeclared change in the deliverable folder, which the check caught, though its reports record other protocol departures.
- The weak point was the orchestrator, which runs and judges its own checks: it recorded undeclared changes in 11 of 247 block checks, mostly from the authors' in-round requests and the environment, and stopped work in only four.

Fitted to this page: a file allow-list per task is a mechanical form of Surgical Changes, and a per-stage check is a form of Goal-Driven Execution. The study suggests the checker should not be the same model that is being checked. With nine self-run features and no comparison arm, it does not show that the gates improve outcomes over ungated work. How verification works elsewhere: [[prompting-and-workflows]], [[agent-evals]].

## What this means for Claude Code users

- These rules fit best in CLAUDE.md as short, standing instructions ([[claude-md-and-memory]]), or installed as a plugin ([[plugins]]).
- Goal-Driven Execution is the same idea as giving Claude a way to verify its work. See the verification guidance in [[prompting-and-workflows]].
- The Karpathy guideline source is a community repo, not a measured study; do not assign Ponytail benchmark results to that separate ruleset.
