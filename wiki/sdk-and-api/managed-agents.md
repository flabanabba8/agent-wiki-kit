---
title: Claude Managed Agents
type: concept
tldr: "Hosted agents: session log, harness, sandbox"
sources:
  - raw/articles/managed-agents-brain-hands.md
  - raw/docs/official/agent-sdk__overview.md
  - raw/docs/official/agent-sdk__hosting.md
  - raw/docs/official/commands.md
  - raw/docs/changelog-2.1.148-to-2.1.270.md
  - raw/docs/changelog-2.1.271-to-2.1.272.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/agentic-2026-11/openai-agents-api.md
  - raw/docs/agentic-2026-11/openai-agents-api-architecture.md
  - raw/docs/agentic-2026-11/claude-managed-agents-memory.md
related: ["[[agent-sdk]]", "[[agent-sdk-deployment]]", "[[long-running-agents]]", "[[context-engineering]]", "[[trustworthy-agents]]", "[[agent-memory]]", "[[multi-agent-systems]]"]
created: 2026-09-15
updated: 2026-11-25
confidence: medium
last_verified: 2026-11-30
aliases: [claude-managed-agents, managed-agents-api, brain-and-hands, meta-harness]
---

# Claude Managed Agents

Managed Agents is a hosted agent harness on the Claude Platform for long-horizon, asynchronous agent work, configured through the Claude API. Anthropic hosts the agent loop. Tool execution runs in an Anthropic-managed cloud sandbox or in a self-hosted sandbox on your own infrastructure. Your application sends events and receives streamed results through the client SDKs, the `ant` CLI or the REST API. It is a separate product from the [[agent-sdk]].

## When to choose it

| You need | Choose |
|---|---|
| Claude Code's agent loop embedded in your own Python or TypeScript process | [[agent-sdk]], self-hosted ([[agent-sdk-deployment]]) |
| Anthropic to host the agent loop, with the sandbox managed by Anthropic or run by you | Managed Agents |
| Direct Claude API calls from any client SDK language, writing the tool loop yourself or using the beta tool runner | Client SDK |

In Claude Code, the bundled `/claude-api` skill loads Managed Agents reference material for your project's language. `/claude-api managed-agents-onboard` walks you through creating a new Managed Agent; new agents get the `auto` permission policy for built-in tools by default (say "run without asking" to opt out). `/claude-api managed-agents-secure` compares an agent's settings with Anthropic's published security guide without changing anything. The skill builds subagent teams on `multiagent_20261001` with dynamic workflows on by default, and leaves sessions in place unless you ask to archive or delete them.

## Architecture: session, brain, hands

Anthropic calls Managed Agents a "meta-harness". It is opinionated about the interfaces around Claude and neutral about the harness that runs behind them. Claude Code is one harness it can host, and task-specific harnesses are others. Three parts of an agent are virtualized, so each can fail or be replaced on its own:

| Component | What it is | Interface (as described by Anthropic Engineering) |
|---|---|---|
| **Session** | An append-only, durable log of everything that happened | `emitEvent(id, event)` writes; `getSession(id)` and `getEvents()` read positional slices |
| **Harness** (the "brain") | A stateless loop that calls Claude and routes its tool calls | `wake(sessionId)` starts a replacement harness from the log |
| **Sandbox and tools** (the "hands") | Execution environments where code runs and files change | `execute(name, input) → string`; `provision({resources})` creates one |

These interface names come from Anthropic's engineering write-up of the design, not from a public API reference.

### What decoupling buys

- **Containers are cattle, not pets.** When session, harness and sandbox share one container, a dead container loses the session, and debugging means opening a shell inside a box that holds user data. With the harness outside, a container failure is just a tool-call error that Claude can react to, and a fresh sandbox is provisioned from a standard recipe.
- **Harness recovery.** The log lives outside the harness, so a crashed harness is replaced with `wake(sessionId)` and picks up from the last event.
- **Latency.** A container is provisioned only when a tool call needs one, so inference can start as soon as pending events are pulled from the log. Anthropic reports that this cut p50 time-to-first-token by roughly 60% and p95 by over 90%.
- **Many brains, many hands.** Stateless harnesses scale out. One brain can reach several execution environments, because any custom tool, MCP server or Anthropic tool sits behind the same `execute` interface, and brains can pass hands to each other. Work can reach resources in a customer VPC without network peering.

## Credentials never reach the sandbox

Code that Claude generates runs where a prompt injection could read the environment. Instead of relying only on narrowly scoped tokens, the design keeps tokens out of the sandbox's reach entirely:

- **Bundled with the resource.** A repository's access token is used to clone the repo while the sandbox initializes, then wired into the git remote. `git push` and `git pull` work inside the sandbox, but the agent never handles the token.
- **Held in a vault.** MCP OAuth tokens are stored in a secure vault. Claude calls MCP tools through a proxy that takes a token tied to the session, fetches the real credential from the vault and calls the external service. The harness never sees any credentials.

This is the same credential-proxy principle recommended for self-hosted agents in [[agent-sdk-deployment]]. The broader containment reasoning is in [[trustworthy-agents]].

## The session is not the context window

Compaction, memory files and context trimming all make irreversible decisions about what Claude keeps, and it is hard to know which tokens later turns will need. Managed Agents keeps the full event log durable, outside the context window. The harness chooses which events to fetch, and can transform them before they reach Claude, for example to raise prompt-cache hit rates. Recoverable storage (the session) is deliberately kept apart from context management (the harness), so context-engineering strategies for future models can change without touching the log. See [[context-engineering]] and [[context-editing-and-memory-tool]].

## Memory stores

Anthropic's Claude blog announced memory for Managed Agents on Apr 23, 2026 as a public beta on the Claude Platform. Memories are files mounted on a filesystem, exportable and manageable through the API; stores can be shared across agents with different access scopes, and changes are tracked in an audit log. The design and documented properties are on [[agent-memory]]. Customer figures in the post (for example Rakuten's reported 97% fewer first-pass errors) are vendor-published.

## Comparison: OpenAI Agents API

OpenAI's Agents API (public beta, announced Sep 10, 2026) is a comparable hosted harness: OpenAI runs the Codex harness, and the application sends input to a session that OpenAI maintains. As documented:

- **Environment.** `environment.type` is `none`, `openai_hosted` (an OpenAI-managed sandbox) or `self_hosted` (your code starts the environment and connects an executor, and owns provisioning, reconnection and shutdown). Launch partners include Blaxel, Cloudflare, Daytona, DigitalOcean, E2B, Modal, Oracle, Runloop and Vercel.
- **Compaction.** Earlier context is compacted automatically as a session nears its limit.
- **Subagents.** The announcement's example sets `multi_agent: { enabled: true, max_concurrent_subagents: 3 }`; each subagent keeps its own context and the main agent merges results.
- **Progress.** Streaming events or webhooks for session state changes.
- **Pricing.** No additional fee beyond tokens and tools, per the announcement.

Both products separate the harness from the sandbox. Customer results in the OpenAI post are vendor-published quotes. For multi-agent trade-offs see [[multi-agent-systems]].

## Other capabilities in the sources

The raw sources mention these only through Claude Code's bundled `claude-api` skill:

- Web search and web fetch domain settings, and memory stores on self-hosted sandboxes.
- Starting deliverable-shaped work with `user.define_outcome`.

For how long-horizon harnesses are structured, see [[long-running-agents]].

> [!note]
> The raw sources do not include the Managed Agents API reference (endpoints, event schemas, pricing, limits). Check platform.claude.com/docs/en/managed-agents/overview for those before building.
