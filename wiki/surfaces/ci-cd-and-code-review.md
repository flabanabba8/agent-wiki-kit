---
title: CI/CD and Code Review
type: how-to
tldr: "Claude in CI, and automated PR review"
sources:
  - raw/docs/official/github-actions.md
  - raw/docs/official/github-actions-cloud-providers.md
  - raw/docs/official/gitlab-ci-cd.md
  - raw/docs/official/code-review.md
  - raw/docs/official/ultrareview.md
  - raw/docs/official/github-enterprise-server.md
  - raw/docs/official/cli-reference.md
  - raw/docs/official/commands.md
  - raw/docs/official/feature-availability.md
  - raw/docs/official/code-review-costs.md
  - raw/docs/official/code-review-customize.md
  - raw/docs/official/code-review-local.md
  - raw/docs/official/code-review-pull-requests.md
  - raw/docs/official/code-review-setup.md
  - raw/docs/official/code-review-troubleshooting.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.273-to-2.1.274.md
  - raw/docs/changelog-2.1.275-to-2.1.282.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[claude-code-on-the-web]]", "[[cloud-providers]]", "[[headless-mode]]", "[[costs-and-usage]]", "[[claude-md-and-memory]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [github-actions, gitlab-ci-cd, code-review-command, automated-pr-review, ultrareview]
valid_until: 2027-03-15
---

# CI/CD and Code Review

Four separate things run Claude against a pull request; pick by who hosts the run.

| | Where it runs | Setup | Best for |
|---|---|---|---|
| **Code Review** | Anthropic infrastructure | An Owner enables it once; no workflow file | Automatic inline review on every PR (Team and Enterprise) |
| **GitHub Actions** | Your GitHub runners | Workflow file plus an auth secret | `@claude` mentions, issue-to-PR, scheduled automation |
| **GitLab CI/CD** | Your GitLab runners | One job in `.gitlab-ci.yml` plus a masked variable | The same on GitLab (beta, maintained by GitLab) |
| **`/code-review`** | Your machine, or the cloud with `ultra` | None | Checking a diff before you push |

## GitHub Actions

`anthropics/claude-code-action` runs Claude Code inside your repository's workflows. Either path needs admin access to the repository.

- **Quick setup**: run `/install-github-app` in the repository. It installs the Claude GitHub App, stores the auth secret, and pushes a branch with the workflow files plus a ready-to-create pull request. It needs github.com remotes and an authenticated GitHub CLI. Press Esc to stop setup partway: Claude Code finishes any change it is already writing, starts no new ones, and the closing message lists what already happened (a pushed branch, a saved secret).
- **Manual setup**: install the [Claude GitHub App](https://github.com/apps/claude), add the secret yourself, and copy `examples/claude.yml` into `.github/workflows/`.

### Authentication and secrets

| Secret | What it is |
|---|---|
| `ANTHROPIC_API_KEY` | A Claude API key; pass it to the `anthropic_api_key` input |
| `CLAUDE_CODE_OAUTH_TOKEN` | A subscription token from `claude setup-token` (Pro, Max, Team, Enterprise); pass it to `claude_code_oauth_token` |

Never commit either one. For an organization, install the app at org level with an organization secret, preferably an API key, since an OAuth token is tied to one person's subscription.

To hold no long-lived secret at all, use workload identity federation: the action exchanges the workflow's GitHub OIDC token for Claude API access through a Console service account, using the `anthropic_federation_rule_id`, `anthropic_organization_id`, and optionally `anthropic_service_account_id` and `anthropic_workspace_id` inputs. The workflow needs `id-token: write` either way, since that permission also backs the action's default GitHub App authentication.

### A working workflow

```yaml
name: Claude Code
on:
  issue_comment:
    types: [created]
  pull_request_review_comment:
    types: [created]
jobs:
  claude:
    if: contains(github.event.comment.body, '@claude')
    runs-on: ubuntu-latest
    permissions:
      contents: write
      pull-requests: write
      issues: write
      id-token: write
      actions: read
    steps:
      - uses: actions/checkout@v6
        with:
          fetch-depth: 1
      - uses: anthropics/claude-code-action@v1
        with:
          anthropic_api_key: ${{ secrets.ANTHROPIC_API_KEY }}
```

`actions: read` lets Claude read CI results; the `if` condition keeps runners idle on unrelated comments.

### Modes and who can trigger runs

- **Interactive mode** (no `prompt` input): Claude waits for the trigger phrase, `@claude` by default and configurable with `trigger_phrase`, in a comment, a PR review, or a new issue's title or body, and replies in a comment.
- **Automation mode** (a `prompt` input): Claude runs on any GitHub event, including `schedule`. Results go to the run log unless the prompt directs Claude to post and it has a tool that can.

Two actor checks run before Claude starts, and the run fails if either rejects: the triggering user needs write access (widen with `allowed_non_write_users` plus your own `github_token`), and bots are rejected unless listed in `allowed_bots`, which also covers scheduled runs GitHub attributes to a bot.

### Useful inputs

`claude_args` passes any CLI argument through — `--max-turns`, `--model`, `--mcp-config`, `--allowedTools`, `--debug`. `settings` takes settings JSON or a path to it. `plugin_marketplaces` and `plugins` install plugins before the run, so `prompt` can invoke a plugin skill such as `/code-review:code-review`; for a repository-local skill, check out first and pass `/skill-name` ([[skills]]). `--allowedTools` pre-approves tools; to pre-approve built-in tools through settings, add a `permissions.allow` rule to the `settings` input ([[permissions-and-modes]]).

To route inference through your own cloud account, set `use_bedrock`, `use_vertex` or `use_foundry` to `"true"` and authenticate via OIDC federation, storing `AWS_ROLE_TO_ASSUME`, the `GCP_*` secrets or the `AZURE_*` secrets instead of a Claude key ([[cloud-providers]]). On public repositories those credential steps run before the write-access check, so add your own access check first if you don't want unauthorized comments to burn runner minutes.

Self-hosted GitHub works with manual setup only: `/install-github-app` is github.com-only, and the GitHub MCP server doesn't work against GitHub Enterprise Server.

### Costs

Each run spends Actions minutes plus tokens or subscription usage. Cap them with `--max-turns`, workflow timeouts and concurrency limits, specific requests, and a concise `CLAUDE.md` — Claude reads it every run ([[claude-md-and-memory]], [[costs-and-usage]]). If CI doesn't run on Claude's commits, stop passing `github_token: ${{ secrets.GITHUB_TOKEN }}` so the action authenticates as the GitHub App.

## GitLab CI/CD

The GitLab integration is in beta and maintained by GitLab. Add `ANTHROPIC_API_KEY` as a masked CI/CD variable under **Settings → CI/CD → Variables**, then one job to `.gitlab-ci.yml`:

```yaml
claude:
  stage: ai
  image: node:24-alpine3.21
  rules:
    - if: '$CI_PIPELINE_SOURCE == "web"'
    - if: '$CI_PIPELINE_SOURCE == "merge_request_event"'
  before_script:
    - apk add --no-cache git curl bash
    - curl -fsSL https://claude.ai/install.sh | bash
    - export PATH="$HOME/.local/bin:$PATH"
  script:
    - /bin/gitlab-mcp-server || true
    - >
      claude
      -p "Task: ${AI_FLOW_INPUT:-'Review this MR and implement the requested changes'}"
      --permission-mode acceptEdits
      --allowedTools "Bash Read Edit Write mcp__gitlab"
```

For GitLab API operations the job uses `CI_JOB_TOKEN`, or a Project Access Token with `api` scope stored as a masked `GITLAB_ACCESS_TOKEN`. Mention-driven triggers need your own listener: a project webhook on comment (note) events that calls the pipeline trigger API with `AI_FLOW_INPUT`, `AI_FLOW_CONTEXT` and `AI_FLOW_EVENT` when a comment contains `@claude`. For Bedrock or Google Cloud's Agent Platform, mint the job's OIDC token with an `id_tokens:` block and exchange it for cloud credentials — no stored keys. Bound cost with `--max-turns` and GitLab's job-level `timeout`.

## Code Review on pull requests

Code Review is a managed service for Team and Enterprise subscriptions on GitHub repositories, including GitHub Enterprise Server and GitHub Enterprise Cloud with data residency (enter the `ghe.com` hostname in the admin setup). It isn't available with Zero Data Retention, the HIPAA configuration or customer-managed encryption keys, and developers on Bedrock, Google Cloud or Foundry still need a Claude organization on a qualifying plan. Several agents read each change with the surrounding code, a verification step filters false positives, the survivors are deduplicated and ranked, and the review posts inline comments, a summary and a check run. By itself a review doesn't approve or block the PR; its result counts toward approvals where the repository has a Claude Approvals policy file, which can also change which PRs get automatic reviews. Reviews run on Anthropic infrastructure with read-only repository access, never build or run your code, don't offer a model choice, and can't run in self-hosted environments.

### Setup (Owner)

1. In **Organization settings > Claude Ship** at claude.ai, turn on the switch under **Review** and click **Turn on** in the dialog.
2. Connect GitHub (pick your instance first for GitHub Enterprise Server) and install the Claude GitHub App; you need the Owner role in Claude, GitHub organization ownership to install the app, and write access to each repository you add.
3. Choose repositories and click the button that adds them (for example **Add 2 repositories**). In the **Choose what Claude does on these repositories** dialog leave **Code review** selected, clear **Steward** unless you also want PR Steward, and click **Turn on**; closing the dialog any other way leaves the repositories added but nothing on. Then open a non-draft test PR; a **Claude Code Review** check run appears within minutes.

Defaults an Owner sets:

| Setting | Options |
|---|---|
| **Review level** (organization default, per-repository override) | Quick (fastest, cheapest), Standard (default), Deep (most thorough) |
| **Review runs** (per repository) | Once after PR creation (open, reopen, ready for review), After every push, Manual (`@claude review`) |
| **Show tips on pull requests** | On by default; Claude posts a short comment when no review starts and why |

A repository added from the dialog starts at After every push, which runs the most reviews. An organization row in the **Repositories** table covers every repository the app can access, including later ones, with the three options plus Off; it needs a github.com organization you own and a monthly spend limit, and personal accounts aren't eligible. Individually changed repositories show as **Custom**. Unlinking a GitHub organization turns off its All repositories setting.

### Reading and requesting reviews

Anyone with write, maintain or admin permission can comment on a PR, as a new top-level comment with the command alone at the start of the first line:

| Command | Effect |
|---|---|
| `@claude review` or `@claude review once` | One review, no subscription to later pushes |
| `@claude review always` | A review plus a subscription to push-triggered reviews |
| `@claude review stop`, `off` or `pause` | Ends the subscription without starting or cancelling a review |

A misspelled `always` or `stop` is read as a plain `@claude review`. In an After-every-push repository you can't stop reviews by comment; convert the PR to a draft instead. Drafts and fork PRs are skipped by automatic reviews; commands still work on them, and `always` on a draft takes effect once it is ready; on a fork `always` doesn't subscribe, so comment `@claude review` for each review. **Re-run** works only on PRs from a branch in the same repository. A review already running on the latest commit isn't duplicated. If the repository also runs the GitHub Action with the default `@claude` phrase, `@claude review` triggers both; set the Action's `trigger_phrase` to something else.

| Marker | Severity | Meaning |
|---|---|---|
| 🔴 | Important | A bug to fix before merging |
| 🟡 | Nit | Minor, worth fixing, not blocking |
| 🟣 | Pre-existing | A bug the PR didn't introduce |

Findings may carry a collapsed **Why this was flagged** section. The check run concludes neutral (or skipped), which GitHub counts as passing for a required check, and its table (open the PR's **Checks** tab and select **Claude Code Review**) lists every finding, including ones GitHub refused as inline comments; those also appear as **Files changed** annotations, and findings without an inline location sit under **Additional findings** in Claude's review on the **Conversation** tab. Resolve a thread to dismiss a finding without a code change (a Claude Approvals check may not count your resolve); a reply leaves the thread open, and the next review reads replies and may resolve the thread or post one follow-up. A push that leaves the PR adding and removing the same lines keeps the earlier result: the check run reads **Code review skipped — no new changes** (no Important finding open) or **Code review not repeated — earlier findings still open**. Later automatic reviews focus on what changed and say in the review body how many findings they left out; `@claude review` covers the whole PR again.

To gate a merge from CI, read the last line of the check run's `output.text` (via `gh api repos/OWNER/REPO/check-runs/CHECK_RUN_ID`), an HTML comment `<!-- bughunter-severity: {"nit":1,"normal":2,"pre_existing":0} -->`. `normal` counts Important findings. Handle in order: title starting `Code review not repeated` (no severity line; open Important findings), title ending `no new changes` (pass), `normal` above zero, and a missing line, which means no verdict, not zero findings.

### Customizing reviews

`CLAUDE.md` gives project context, and a change that clearly breaks one of its rules can be flagged at a fitting severity (the root file and parent-directory files of each changed file are read, plus a subdirectory's when the PR changes a file under it). `REVIEW.md` is review-only text for the finding and verification agents and the final step; use it to redefine Important, cap nits, skip paths, add checks, or demand evidence. The local `/code-review` command reads `CLAUDE.md` and the root `REVIEW.md` from the `origin` default branch as of your last fetch (v2.1.333 or later); with a commit range or no target it also follows the default branch's subdirectory `REVIEW.md` files for changed subdirectories (v2.1.334 or later).

- **Branch**: `REVIEW.md` is read from the PR's base branch or the default branch, never from the PR's own changes. Severity lowering, exclusions and nit caps are honored only from a protected branch (a classic rule or ruleset on the default branch; a ruleset only on another branch). With an unprotected default branch only the root file is read; if protection can't be confirmed, nothing is read.
- **Subdirectory files** apply only on a protected branch and not under test, example, generated or third-party directory names such as `tests`, `fixtures`, `examples`, `generated`, `vendor` or `node_modules`; they share 150,000 bytes beyond the root file.
- **Includes**: a line holding only `@file-name` in the root `REVIEW.md` is replaced by that root-level file's content, on a protected branch only; at most 8 files, 150,000 bytes combined, 64 Markdown links (http, https, mailto and `#` links don't count; exceeding it skips the whole root file). Included files can't include more.
- **Skill files**: `@.claude/skills/<folder>/SKILL.md` includes the skill body only (no frontmatter semantics, `!` commands, `$ARGUMENTS` or supporting files); at most 8 skill lines, 30,000 bytes each, regular files only, and exclusions or nit caps must live in `REVIEW.md`, not the skill.

### Cost and usage

Billing is per token through usage credits, separate from plan usage and charged to the organization, not the PR author, even on Bedrock, Google Cloud or Foundry. There is no flat price; it scales with review level, change size, code complexity and number of candidate issues, multiplied by how often reviews run; a Claude Approvals policy file can start reviews that **Review runs** wouldn't. To estimate, pilot a few repositories on Once or Manual, in **Organization settings > Claude Ship** click **Edit** on each repository's row in the **Repositories** table and read **Cost**, then multiply by monthly PRs (and pushes per PR for After every push). Code Review has no monthly spend limit of its own, including on a trial of your plan, until one is set. Set a monthly limit for the Claude Code Review service at claude.ai/admin-settings/usage; reviews are also skipped when the organization limit or credits balance runs out or what remains is below one review's expected cost. A skipped review gets a PR comment starting "⚠️ Code review skipped" (and sometimes a **Code review declined** check run) naming the cap, empty credits or "too low" cause; after an Owner restores budget, comment `@claude review`. The analytics page at claude.ai/analytics/code-review shows PRs reviewed, cost this month, auto-resolved comments, findings by severity and a per-repository breakdown (estimated at list price, so it can differ from the invoice); admin settings can export costs as CSV.

### Troubleshooting

Start with the check run title: **queued** or **in progress** means wait; **found no issues** means none posted; **failed** or **timed out** means comment `@claude review` or click **Re-run** (not on forks; a review whose session was interrupted is retried once automatically); **declined** means read the budget message; **Code review not run: no policy rule uses it** means the repository's Claude Approvals policy asks for no review, so comment `@claude review` or name Code Review in a rule that has a `verdict`. With no check run, confirm the switch under **Review** is on, the repository is listed and the app can access it, the PR isn't a draft, and for Manual repositories that someone commented. A 👀 reaction doesn't prove a review started. A repository missing from **Add a repository** needs the app installed with access to it. Check-run notes about `REVIEW.md` say the default branch is unprotected (root file only), protection couldn't be confirmed (nothing read), links or changed linked files caused the root file or some subdirectory files to be skipped, or include lines were skipped.

## Review locally with /code-review

`/code-review` reviews your branch's commits ahead of upstream plus uncommitted changes, reporting correctness bugs; `/review` is an alias. Pass a target instead: a path, a PR number, a branch, or a range like `main...my-feature`.

- `--fix` applies findings to the working tree. A background review's edits sit outside session checkpoints, so `/rewind` won't undo them.
- `--comment` posts findings as inline comments on a GitHub pull request, or one note on a GitLab merge request through the `glab` CLI (v2.1.257 or later; pass the MR as a URL or `!123`, since a bare number or branch counts as an MR only when origin is on gitlab.com; without `glab` the findings print in the terminal).
- `--max-findings <n>`, `all` or `default` raises or resets the findings limit (32 where the review reports through the findings tool); later reviews reuse the value until you pass `default`, but a value typed in a `-p` run isn't remembered (v2.1.288 or later).
- On Claude Opus 5.5 and Fable models below `max` effort, the review hides pre-existing bugs and nits by default; `--include-nits` and `--include-pre-existing` show them (v2.1.339 or later; the default also applies to `claude -p` and the Agent SDK from v2.1.347). A nit or pre-existing bug still appears when marked as a security problem or a `REVIEW.md` violation (category `security` or `review-md` in `-p` text or JSON output).
- Effort levels `low` through `max` trade coverage for confidence: `low` reports only what it is most confident in, `medium` through `max` broaden coverage. With no level, the review reuses the last level you typed (a level typed in `-p` or with `ultra` doesn't update it); if none was ever typed it uses the session's effort.
- Text after the level and flags is the review target, even if it starts with another command name; with `ultra`, a single word is a base branch or PR number and longer text becomes a note attached to the review. Run `/code-review` without `ultra` in scheduled tasks, since a session-scoped scheduled task never launches the cloud review.
- In a host that asks for a findings list, such as the desktop app, findings come back through the `ReportFindings` tool as a list with file location, one-sentence summary and a category tag; later fixes mark each entry fixed, skipped or no change needed.

To find out which of your past bugs `/code-review` catches, or to test a `REVIEW.md` change before merging it, run `/eval-builder` (needs a Claude subscription sign-in, v2.1.346 or later and feature-flag fetching).

In cloud sessions it follows a repository's `REVIEW.md`. It runs as a background subagent with its own context window, so it doesn't fill your conversation, and runs in the foreground when another review is already going, in non-interactive runs ([[headless-mode]]), or with `CLAUDE_CODE_DISABLE_BACKGROUND_TASKS` set to `1`. Claude can start it unprompted, and a scheduled task can too; a `skillOverrides` entry of `"code-review": "user-invocable-only"` restricts it to commands you type.

## The multi-agent ultra review

`/code-review ultra` runs the deep review as a cloud session on Anthropic's infrastructure: a fleet of reviewer agents in a cloud sandbox, every finding independently reproduced and verified, nothing running locally. Where it's available, `/ultrareview` is an alias. Branch review uploads the repository state under the same rules as sending a local repository to a cloud session ([[claude-code-on-the-web]]). It needs claude.ai authentication and isn't available on cloud providers or with Zero Data Retention, where `/code-review ultra` runs a local review instead.

- Scope with no argument: your branch against the default branch, including staged and uncommitted work. Pass a base branch or commit (`/code-review ultra develop`) to change the base, a PR number (`/code-review ultra 1234`) to review a pull request (github.com only: for a GitHub Enterprise Server repository, run it without a number to review your local branch), or plain words to attach a note to the review.
- Limits: up to 500 changed files and 8,000 changed lines for a branch review; if a github.com repository is too large to bundle, push a draft PR and review by number. In PR mode the sandbox clones from github.com with the GitHub account connected to your Claude account, which needs read access, and nothing is uploaded from your machine.
- Edge cases: an empty diff is refused with a hint (switch branch, commit, or pass another base). A repository's first commit, or a branch with no merge base, is reviewed whole only after you confirm in the launch dialog or run the subcommand yourself; `claude -p` refuses both.
- On a github.com PR you can post the findings as one plain comment from your own GitHub account (`--post`; `--no-post` is the default). Claude Code sends the review's session ID to the Anthropic API, which posts the stored findings, so keep the session open until the review finishes.
- A run takes 5 to 15 minutes as a background task; track or stop it with `/tasks` (stopping asks for confirmation). Key files such as `id_rsa` and `kubeconfig` stay on your machine. If the review's cloud session is archived or deleted, or you switch accounts, Claude reports it stopped or not found.
- Pricing: 3 one-time free runs on Pro, Max and Ultra, none on Team or Enterprise, then roughly $5-25 per review in usage credits, which must be turned on (check with `/usage-credits`).

From CI or a script, use the subcommand, which blocks until findings arrive and prints them to stdout: `claude ultrareview 1234 --json`, with `--timeout <minutes>` (default 45) and `--post`. It requires workspace trust: on a terminal it asks `Trust <folder>? [y/N]`; otherwise (and with `CI` set) it exits with `Error: Workspace not trusted` unless you append `--trust-workspace` (no value, v2.1.309 or later; put the PR number or base branch before it) or set `CLAUDE_CODE_DISABLE_ULTRAREVIEW_TRUST_CHECK=1`. It exits 0 when the review completes, 1 on failure, stop or timeout, and 130 on Ctrl-C; progress goes to stderr. Running it yourself is consent to the charge; when Claude runs it through the Bash tool, the whole-repository fallback is refused. In a `claude -p '/code-review ultra'` run Claude Code launches the review and prints a tracking link without waiting, and stops before launching if the run would bill usage credits.
