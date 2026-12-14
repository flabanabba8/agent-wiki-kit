---
title: Cloud Providers (Bedrock, Google Cloud, Foundry, Claude Platform on AWS)
type: how-to
tldr: "Run Claude Code on AWS, GCP or Azure"
sources:
  - raw/docs/official/third-party-integrations.md
  - raw/docs/official/feature-availability.md
  - raw/docs/official/amazon-bedrock.md
  - raw/docs/official/google-vertex-ai.md
  - raw/docs/official/microsoft-foundry.md
  - raw/docs/official/claude-platform-on-aws.md
  - raw/docs/official/admin-setup.md
  - raw/docs/official/data-usage.md
  - raw/docs/official/model-config.md
  - raw/docs/official/claude-models-on-google-cloud-anthropic-managed.md
  - raw/docs/changelog-2.1.299-to-2.1.325.md
  - raw/docs/changelog-2.1.339-to-2.1.341.md
related: ["[[llm-gateways]]", "[[enterprise-admin]]", "[[models-and-effort]]", "[[data-and-privacy]]", "[[settings]]"]
created: 2026-09-15
updated: 2026-12-14
confidence: high
last_verified: 2026-12-14
aliases: [bedrock-setup, vertex-ai-setup, claude-models-on-google-cloud, anthropic-managed-google-cloud, microsoft-foundry-setup, claude-platform-on-aws, third-party-providers]
valid_until: 2027-03-15
---

# Cloud Providers

Claude Code can run its model traffic through a cloud provider instead of a claude.ai or Console login. Pick this when you want to inherit existing AWS, GCP or Azure compliance controls, IAM and billing. For most organizations the docs still recommend Claude for Teams or Enterprise, which needs no infrastructure and covers both Claude Code and Claude on the web in one subscription ([[enterprise-admin]]). To put a proxy or gateway in front of a provider, see [[llm-gateways]].

## Choose a provider

| | Amazon Bedrock | Claude Platform on AWS | Google Cloud (Anthropic managed) | Google Cloud (Google managed: Agent Platform) | Microsoft Foundry |
|---|---|---|---|---|---|
| Enable with | `CLAUDE_CODE_USE_BEDROCK=1` (Mantle: `CLAUDE_CODE_USE_MANTLE=1`) | `CLAUDE_CODE_USE_ANTHROPIC_AWS=1` | `CLAUDE_CODE_USE_ANTHROPIC_GOOGLE_CLOUD=1` | `CLAUDE_CODE_USE_VERTEX=1` | `CLAUDE_CODE_USE_FOUNDRY=1` |
| Who runs inference | AWS | Anthropic's API, with AWS auth and AWS Marketplace billing | Anthropic's API, reached through your Google Cloud project, with Google credentials, IAM and Marketplace billing | Google | Depends on the deployment's hosting option |
| Auth | AWS credentials or Bedrock API key | SigV4 AWS credentials or workspace API key | Google Application Default Credentials (`roles/claude.user`) | GCP credentials | API key, Entra ID or bearer token |
| Cost tracking | AWS Cost Explorer | AWS Cost Explorer | GCP Billing | GCP Billing | Azure Cost Management |
| Enterprise controls | IAM policies, CloudTrail | IAM policies, CloudTrail | IAM roles | IAM roles, Cloud Audit Logs | RBAC policies, Azure Monitor |
| Setup wizard | Yes (`/setup-bedrock`) | No | No | Yes (`/setup-vertex`) | No |

Prompt caching is on by default on all of them. The Agent Platform variable names keep the `VERTEX` spelling, and the login menu labels it "Google Vertex AI". If `CLAUDE_CODE_USE_BEDROCK` or `CLAUDE_CODE_USE_FOUNDRY` is set, it takes precedence over Claude Platform on AWS. Which Google Cloud offering you use depends on who manages it: Claude Models on Google Cloud (Anthropic managed) is the Anthropic-run API; Agent Platform (formerly Vertex AI) is Google-managed. On Bedrock, Agent Platform and Foundry, `/logout` is unavailable because the cloud credentials handle authentication.

> [!contradiction]
> `feature-availability.md` labels Microsoft Foundry "Anthropic-operated". `microsoft-foundry.md` and `data-usage.md` say each deployment's hosting option decides whether inference runs on Azure or on Anthropic infrastructure.

## Amazon Bedrock

**Wizard path:** in the Bedrock console, open the Model catalog, pick an Anthropic model and submit the use-case form (once per AWS account; AWS Organizations can submit it from the management account with `PutUseCaseForModelAccess`). Then run `claude`, choose **3rd-party platform → Amazon Bedrock**. The wizard writes the result to the `env` block of `~/.claude/settings.json`, or to `$CLAUDE_CONFIG_DIR/settings.json` if that variable is set.

**Manual path** (CI, scripted rollouts):

```bash
export CLAUDE_CODE_USE_BEDROCK=1
export AWS_REGION=us-east-1          # optional if your profile sets a region
# export ANTHROPIC_BEDROCK_BASE_URL=https://bedrock-runtime.us-east-1.amazonaws.com
```

- **Credentials** come from the AWS SDK default chain: `aws configure`, `AWS_ACCESS_KEY_ID`/`AWS_SECRET_ACCESS_KEY`/`AWS_SESSION_TOKEN` (the token only for temporary credentials), `aws sso login` plus `AWS_PROFILE`, `aws login` (AWS CLI 2.32.0 or later, browser sign-in with console credentials), or a Bedrock API key in `AWS_BEARER_TOKEN_BEDROCK` (a bearer token valid only for Bedrock; AWS prefers short-term keys of up to 12 hours for production). Machines that already supply credentials, such as EC2 instance profiles or ECS task credentials, need no further setup. Resolved credentials are cached until five minutes before expiry, or for one hour if they carry no expiry. `CLAUDE_CODE_SKIP_AWS_CRED_CACHE=1` disables the cache, and `CLAUDE_CODE_AWS_CHAIN_RESOLVE_TIMEOUT_MS` raises the 60-second timeout of the resolve that fills the cache (with the cache off, each request resolves without that limit). The cache doesn't cover Bedrock API keys.
- **Region order:** `AWS_REGION` → `AWS_DEFAULT_REGION` → the active profile's `region` → `us-east-1`.
- **Credential refresh settings:** `awsAuthRefresh` runs only when credentials are expired, for example `aws sso login --profile myprofile`, and its output is shown. `awsCredentialExport` runs at every session start and must print JSON `Credentials` (`AccessKeyId`, `SecretAccessKey`, `SessionToken`, optional `Expiration`). If VPNs or TLS inspection make SSO browser tabs spawn in a loop, remove `awsAuthRefresh` and run `aws sso login` by hand.
- **IAM:** allow `bedrock:InvokeModel`, `bedrock:InvokeModelWithResponseStream`, `bedrock:ListInferenceProfiles` and `bedrock:GetInferenceProfile` on inference-profile, application-inference-profile and foundation-model resources, plus `aws-marketplace:ViewSubscriptions`/`Subscribe` conditioned on `aws:CalledViaLast = bedrock.amazonaws.com`.
- **Inference profile prefixes:** built-in defaults resolve to cross-region profile IDs by region: `us-gov-*`→`us-gov.`, `us-*`→`us.`, `eu-*`→`eu.`, `ap-*`→`apac.`, all others→`global.`. `ANTHROPIC_BEDROCK_REGION_PREFIX` (`us`, `eu`, `apac`, `jp`, `au`, `global`) changes the preferred prefix without pinning. GovCloud always uses `us-gov.`.
- **Several versions per family:** map Anthropic IDs to application inference profile ARNs with the `modelOverrides` setting. They then show in `/model` and apply to `--model` and `ANTHROPIC_MODEL`.
- **Service tiers:** `ANTHROPIC_BEDROCK_SERVICE_TIER` = `default`, `flex` or `priority`.
- **Guardrails:** send `X-Amzn-Bedrock-GuardrailIdentifier` and `X-Amzn-Bedrock-GuardrailVersion` through `ANTHROPIC_CUSTOM_HEADERS` in the settings `env` block.
- **Mantle endpoint** serves Claude through the Anthropic API shape. It uses IDs such as `anthropic.claude-haiku-4-5` (for example `claude --model anthropic.claude-haiku-4-5`) and has its own model lineup. Without a gateway, with both `CLAUDE_CODE_USE_BEDROCK` and `CLAUDE_CODE_USE_MANTLE` set, Mantle-format IDs go to Mantle and all other IDs go to the Invoke API. List Mantle IDs in `availableModels` to show them in the picker. Override the URL with `ANTHROPIC_BEDROCK_MANTLE_BASE_URL`. Mantle has its own IAM actions: grant `bedrock-mantle:CreateInference` and `bedrock-mantle:CountTokens`, because the `bedrock:` actions don't cover it. A Mantle `403` that names a `bedrock-mantle:` action means a missing grant; one that names no action (with valid credentials) means the account lacks access to that model.
- Bedrock service tier: to cover background sessions started from a terminal, set `ANTHROPIC_BEDROCK_SERVICE_TIER` in the settings `env` block. With a Claude apps gateway, set guardrails on the gateway instead ([[llm-gateways]]).
- Claude Code uses the Bedrock Invoke API, not Converse. WebSearch is unavailable. `CLAUDE_CODE_DISABLE_BEDROCK_CONTENT_TYPE_GUARD` is the variable named by the error for a gateway that rewrites the event-stream `Content-Type`. "on-demand throughput isn't supported" means you should use an inference profile ID.

## Claude Platform on AWS

This is Anthropic's own API, with the same models and API features as the Claude API, reached with AWS authentication and billed through AWS Marketplace. Subscribing creates a **separate Anthropic organization**, so Console keys from an existing organization don't work with it.

```bash
export CLAUDE_CODE_USE_ANTHROPIC_AWS=1
export ANTHROPIC_AWS_WORKSPACE_ID=wrkspc_01ABCDEFGHIJKLMN   # required
export AWS_REGION=us-east-1
# or: export ANTHROPIC_AWS_API_KEY=your-workspace-api-key   (takes precedence over SigV4)
```

The base URL is `https://aws-external-anthropic.{region}.api.aws`; override it with `ANTHROPIC_AWS_BASE_URL`. `awsAuthRefresh` works here too. `/login` → **Claude Platform on AWS · refresh credentials** re-runs it without a restart. The Advisor works here (v2.1.300 or later) but not on Bedrock. A `403`/`AccessDenied` response points at missing `aws-external-anthropic` IAM actions or a stale API key.

## Google Cloud (Anthropic managed)

The Claude API run by Anthropic and reached through your Google Cloud project (Claude Code v2.1.307 or later). Prerequisites: a project with the account setup complete, the `roles/claude.user` IAM role on it for each Google or service account that runs Claude Code, the `claude.googleapis.com` service enabled, and your project ID and `wrkspc_` workspace ID.

1. Create credentials: `gcloud auth application-default login` (unset `GOOGLE_APPLICATION_CREDENTIALS` first, because that file wins), or point `GOOGLE_APPLICATION_CREDENTIALS` at a service account key file.
2. Put the variables in the settings `env` block, or in managed settings for a team (each developer still needs the role and their own login):

```json
{
  "env": {
    "CLAUDE_CODE_USE_ANTHROPIC_GOOGLE_CLOUD": "1",
    "ANTHROPIC_GOOGLE_CLOUD_PROJECT": "my-project-id",
    "ANTHROPIC_GOOGLE_CLOUD_WORKSPACE_ID": "wrkspc_01ABCDEFGHIJKLMN"
  }
}
```

- `ANTHROPIC_GOOGLE_CLOUD_WORKSPACE_ID` is required unless `ANTHROPIC_GOOGLE_CLOUD_BASE_URL` is set; the project is recommended (it falls back to `GOOGLE_CLOUD_PROJECT`); `ANTHROPIC_GOOGLE_CLOUD_LOCATION` defaults to `global`. `ANTHROPIC_GOOGLE_CLOUD_BASE_URL` replaces the built URL, for example with a gateway, and `CLAUDE_CODE_SKIP_ANTHROPIC_GOOGLE_CLOUD_AUTH=1` stops Claude Code sending a Google token when the gateway attaches credentials.
- No Anthropic login or logout is needed. Pin models with the `ANTHROPIC_DEFAULT_*_MODEL` variables using Claude API model IDs such as `claude-opus-5-5` and `claude-haiku-4-5-20251001`.
- `claude auth status --text` prints the same provider lines as `/status`.
- Troubleshooting: remove `CLAUDE_CODE_USE_BEDROCK`, `CLAUDE_CODE_USE_FOUNDRY` and `CLAUDE_CODE_USE_ANTHROPIC_AWS` from your shell and settings (`CLAUDE_CODE_USE_VERTEX` may stay). `No workspace ID found` and `No project was given` mean the matching variable is unset. `Could not load Google Cloud credentials` or `credentials expired or invalid` means repeating step 1 (a new key for a key file); `Google Cloud authentication failed` also needs the `GCP project` and `Workspace ID` lines in `/status` checked, plus the role and the `claude.googleapis.com` service.

## Google Cloud's Agent Platform (Google managed)

```bash
gcloud config set project YOUR-PROJECT-ID
gcloud services enable aiplatform.googleapis.com
# request Claude model access in Model Garden (may take 24-48 hours)

export CLAUDE_CODE_USE_VERTEX=1
export CLOUD_ML_REGION=global            # or eu / us / us-east5
export ANTHROPIC_VERTEX_PROJECT_ID=YOUR-PROJECT-ID
# export VERTEX_REGION_CLAUDE_HAIKU_4_5=us-east5   # per-model override when a model lacks global
```

- Credentials use the standard Application Default Credentials chain, including X.509 Workload Identity Federation through `GOOGLE_APPLICATION_CREDENTIALS`. Requests go to the project in `ANTHROPIC_VERTEX_PROJECT_ID` even if `GCLOUD_PROJECT`, `GOOGLE_CLOUD_PROJECT` or the credential file names another project.
- In an organization managed in Anthropic's Enterprise Admin Console, `/login` offers Google sign-in, which is used instead of your own gcloud credentials (v2.1.340+). If requests are refused because a credential file names your own token service, set `CLAUDE_CODE_GOOGLE_CREDENTIAL_HOSTS` to that service's host in the environment (v2.1.341+).
- The `gcpAuthRefresh` setting (for example `gcloud auth application-default login`) runs when credentials are expired and times out after three minutes.
- A malformed `VERTEX_REGION_CLAUDE_*` value falls back to `CLOUD_ML_REGION`, and a malformed `CLOUD_ML_REGION` falls back to `us-east5`.
- IAM: `roles/aiplatform.user` (it includes `aiplatform.endpoints.predict`).
- MCP tool search is on by default for Claude 4.5-generation models and later. Older models load tool definitions upfront.
- Fast mode works on Fable 5.2 in the `global`, `us` and `eu` regions, falling back to standard speed if Agent Platform refuses it.
- For "model not found" 404s, confirm the model is enabled in Model Garden and offered at your location. Some models exist only on `global` or multi-region endpoints. For 429s, check that both the primary and the small/fast model exist in your region, or use `global`.

## Microsoft Foundry

Create a resource in the Foundry portal and one deployment each for Opus, Sonnet and Haiku, choosing a specific model version rather than auto-update. There is no wizard; environment variables are the only configuration path.

```bash
export CLAUDE_CODE_USE_FOUNDRY=1
export ANTHROPIC_FOUNDRY_RESOURCE={resource}
# or: export ANTHROPIC_FOUNDRY_BASE_URL=https://{resource}.services.ai.azure.com/anthropic
export ANTHROPIC_FOUNDRY_API_KEY=your-azure-api-key   # option A
# option B: leave both key vars unset and use the Azure default credential chain (az login)
# option C: export ANTHROPIC_FOUNDRY_AUTH_TOKEN=...   (wins over A and B)
```

RBAC: the `Foundry User` (formerly `Azure AI User`) or `Cognitive Services User` role on the Foundry resource, or a custom role with the `Microsoft.CognitiveServices/accounts/providers/*` data action. Repeated connection errors on the first prompt usually mean `ANTHROPIC_FOUNDRY_RESOURCE` still holds a placeholder.

## Pin model versions

Pin models before rolling out to a team using `ANTHROPIC_DEFAULT_FABLE_MODEL`, `ANTHROPIC_DEFAULT_OPUS_MODEL`, `ANTHROPIC_DEFAULT_SONNET_MODEL` and `ANTHROPIC_DEFAULT_HAIKU_MODEL`. Without pins, aliases resolve to Claude Code's built-in default for that provider, which can lag the newest release and may not be enabled in your account.

| Provider | Unpinned `opus` | Unpinned `sonnet` | Background (small/fast) tasks |
|---|---|---|---|
| Bedrock (Invoke API) | Opus 5.5 (primary model default) | Sonnet 4.5 | Default Sonnet model |
| Bedrock (Mantle alone) | Opus 5.5 | Sonnet 5 | Primary model |
| Agent Platform | Opus 5.5 (`claude-opus-5-5` primary) | Sonnet 5.5 | Default Sonnet model (Sonnet 5.5) |
| Foundry | Opus 5.5 | Sonnet 5.5 | Primary model |
| Claude Platform on AWS | Opus 5.5 | Sonnet 4.6 | — |

```bash
# Bedrock example (cross-region inference profile IDs)
export ANTHROPIC_DEFAULT_OPUS_MODEL='us.anthropic.claude-opus-4-8'
export ANTHROPIC_DEFAULT_SONNET_MODEL='us.anthropic.claude-sonnet-4-6'
export ANTHROPIC_DEFAULT_HAIKU_MODEL='us.anthropic.claude-haiku-4-5-20251001-v1:0'
```

- The unpinned primary model on Bedrock and Agent Platform is an Opus model, billed at Opus rates. To keep Sonnet as primary (Sonnet 4.5 on Bedrock, Sonnet 5 on Agent Platform), set `ANTHROPIC_MODEL` to its full ID. On the Bedrock Invoke API and Agent Platform, a deployment that steers `ANTHROPIC_DEFAULT_SONNET_MODEL` without `ANTHROPIC_DEFAULT_OPUS_MODEL` keeps the steered Sonnet as default unless `enforceAvailableModels` is on.
- **Sonnet 4.5 retires on Agent Platform, Foundry, Claude Platform on AWS and Claude Models on Google Cloud (Anthropic managed) on November 30, 2026.** On any Claude Code version, replace Sonnet 4.5 in `ANTHROPIC_DEFAULT_SONNET_MODEL`, `ANTHROPIC_MODEL`, `--model` and `availableModels`. Before v2.1.332 on Agent Platform or Foundry, the `sonnet` alias resolves to Sonnet 4.5, so set `ANTHROPIC_DEFAULT_SONNET_MODEL` to a newer model (such as `claude-sonnet-5`, or your deployment name on Foundry) and also set `ANTHROPIC_DEFAULT_OPUS_MODEL` to keep the default model on Opus. Requests to Sonnet 4.5 then fail, including background tasks.
- Without `ANTHROPIC_DEFAULT_HAIKU_MODEL`, the `haiku` alias resolves to Haiku 4.5 on Bedrock and Agent Platform. To use Haiku 5.5 there (v2.1.293+), run `claude --model claude-haiku-5-5`; on Bedrock this covers the Invoke API.
- Setting `ANTHROPIC_DEFAULT_HAIKU_MODEL` moves background tasks such as session titles onto Haiku. Choosing a primary model with `--model`, `ANTHROPIC_MODEL` or `model` moves them onto that model.
- **Startup model checks** run on Bedrock and Agent Platform. An older pin triggers a prompt to update it, except for a pin in managed `env` or an application inference profile ARN (update to v2.1.314+ if the prompt keeps returning for a managed pin). A missing default falls back, for that session only, to earlier versions and then to Sonnet. A model your account can't invoke can be remembered as refused for up to a day (rechecked after ten minutes); `CLAUDE_CODE_SKIP_MODEL_ACCESS_MEMORY=1` turns the memory off. With `enforceAvailableModels` in managed settings (v2.1.287+), the checks use only models `availableModels` permits, written as the IDs the checks would send (including the region prefix on Bedrock). If a model is rejected mid-session, Claude Code switches with a `Switched to <fallback> because <model> is not available` message, unless the session is on a pinned model or an ARN, is still on the specific Sonnet or Opus version it started on (such as with `--model`), or you last set `/model` to a specific non-default Sonnet or Opus version in it; then the request fails, and `/model` with a model highlighted and `s` switches this session. `CLAUDE_CODE_DISABLE_MODEL_ACCESS_FALLBACK=1` makes rejected requests fail instead (remove any fallback model chain too). On Foundry a missing default deployment falls back to an older model of that family or the request fails.
- **1M context:** on Bedrock (Invoke and Mantle), Agent Platform and Foundry, Fable models, Sonnet 5 and later, Haiku 5.5 (on Bedrock, the Invoke API only) and Opus 4.7 and later run with 1M by default (v2.1.287+), with no `[1m]` suffix. `CLAUDE_CODE_DISABLE_1M_CONTEXT=1` keeps 200K. For Opus 4.6 and Sonnet 4.6, append `[1m]` to the pinned ID. An application inference profile ARN gets 1M when a `modelOverrides` entry maps its model to it. On Foundry, Claude Code reads the model from the deployment name, so name deployments with the model ID (such as `claude-opus-4-8`) or map them with `modelOverrides`; an unmatched name is assumed to have a 1M window.

Aliases, effort and fallback behaviour are covered on [[models-and-effort]].

## Feature differences

The CLI works on every provider, as do these local features: the Agent SDK, IDE extensions, subagents, hooks, skills, plugins, MCP, checkpoints, sandboxing, Workflows, OpenTelemetry and managed-settings files. Features that need a claude.ai subscription do not work on any of these providers, including cloud sessions ([[claude-code-on-the-web]]), Desktop (except through Claude Desktop on 3P), routines (cloud scheduled tasks), Code Review, Remote Control, Chrome and Artifacts.

| Feature | Bedrock | Platform on AWS | Google (Anthropic managed) | Google (Agent Platform) | Foundry |
|---|---|---|---|---|---|
| Web search | ✗ | ✓ | ✓ | Opus 4, Sonnet 4, Haiku 4.5 and later | ✓ |
| Fast mode | ✗ | ✗ | ✗ | Fable 5.2 (`global`, `us`, `eu`) | ✗ |
| Advisor | ✗ | v2.1.300+ | v2.1.300+ | ✗ | ✗ |
| Channels | ✗ | ✗ | ✗ | ✗ | ✗ |
| Code Mode | ✓ (experimental) | ✓ (experimental) | ✓ (experimental) | ✓ (experimental) | ✓ (experimental) |
| Auto mode | Sonnet 5+, Opus 4.7+, Haiku 5.5, Fable | ✓ | ✓ | Sonnet 5+, Opus 4.7+, Haiku 5.5, Fable | Sonnet 5+, Opus 4.7+, Haiku 5.5, Fable |
| GitHub Actions | ✓ | ✗ | ✗ | ✓ | ✓ |
| GitLab CI/CD | ✓ | ✓ | ✓ | ✓ | ✗ |
| Analytics dashboard, server-managed settings | ✗ | ✗ | ✗ | ✗ | ✗ |
| Zero Data Retention | Per AWS agreement | Qualified accounts | On request | Per Google Cloud agreement | Per Azure agreement |

`/design-sync`, `/import` and `/eval-builder` are unavailable on every provider. Organization model and effort controls from the claude.ai admin console don't reach these sessions, so use managed `availableModels`, `model` and `maxEffortLevel` instead ([[enterprise-admin]]). Server-managed settings from claude.ai also don't reach a Console API key session. As alternatives, use `/loop` instead of `/schedule`, and GitHub Actions or GitLab CI/CD for cloud runs ([[ci-cd-and-code-review]]). Cross-session messaging works between sessions on the same machine only (v2.1.248+). Tool search isn't supported on Foundry deployments hosted on Azure, nor on Agent Platform models older than Opus 4.5, Sonnet 4.5 and Haiku 4.5. Error reporting and telemetry to Anthropic are off by default on Bedrock, Agent Platform, Foundry and Claude Platform on AWS ([[data-and-privacy]]). To limit which of these providers a machine may use, set `allowedProviders` ([[enterprise-admin]]).

## Verify

Run `/status`. The `API provider` line shows `Amazon Bedrock`, `Amazon Bedrock (Mantle)`, `Claude Platform on AWS`, a value containing `on Google Cloud` (Anthropic managed), `Google Vertex AI` or `Microsoft Foundry`, along with the region, project, workspace or resource. If that line is missing, the variables never reached the process. Export them in the launching shell, or put them in the settings `env` block ([[settings]]).
