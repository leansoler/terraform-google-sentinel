# Sentinel Serverless QA Runtime — Google Cloud Terraform Module (`leansoler/sentinel/google`)

[![Terraform Registry](https://img.shields.io/badge/terraform-registry-623CE4?logo=terraform)](https://registry.terraform.io/modules/leansoler/sentinel/google)
[![Terraform Version](https://img.shields.io/badge/terraform-%3E%3D%201.5.0-623CE4?logo=terraform)](https://www.terraform.io)
[![Google Provider](https://img.shields.io/badge/provider-hashicorp%2Fgoogle%20%3E%3D%206.0-4285F4?logo=googlecloud)](https://registry.terraform.io/providers/hashicorp/google/latest)
[![License](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](https://opensource.org/licenses/Apache-2.0)

Official Terraform module for deploying **Sentinel** (`@sentinel/*`) — the cloud-native, 100% automated post-merge black-box QA platform — directly inside a **Customer-Hosted Google Cloud Platform (GCP) Bring-Your-Own-Cloud (BYOC)** perimeter.

---

## Architecture Provisioned

```mermaid
flowchart LR
    GH["GitHub / Jira Webhooks"] --> CP["Cloud Run Service (@sentinel/control-plane)"]
    CP --> FS[("Cloud Firestore (Native)")]
    CP --> SM["Secret Manager"]
    CP -->|"run.jobs.run"| AR["Cloud Run Job (@sentinel/agent-runner)"]
    AR -->|"Direct VPC Egress (Optional)"| Stage["Staging Web Application"]
    AR --> GCS[("GCS Artifacts (7d PASS / 30d FAIL)")]
    Budget["Cloud Billing Budget (50% / 80% / 100%)"] --> PubSub["Pub/Sub Circuit-Breaker"]
    PubSub --> CP
```

This module provisions:
1. **`@sentinel/control-plane` (Cloud Run v2 Service)**: Scale-to-zero (`min_instance_count = 0`) Fastify API, webhook gateway, quota & circuit-breaker controller, and embedded `/dashboard`.
2. **`@sentinel/agent-runner` (Cloud Run v2 Job)**: Ephemeral single-run headless browser worker (Stagehand + Playwright) with a 5-minute hard timeout (`300s`) and `max_retries = 0`.
3. **Cloud Firestore (Native Mode)**: Multi-tenant metadata store (`tenants/{tenantId}/projects/{projectId}/runs/{runId}`).
4. **Google Cloud Storage (`sentinel-artifacts-*`)**: Evidence bucket with Uniform Bucket-Level Access (UBLA) and automated 7-day `PASS` / 30-day `FAIL` retention lifecycle rules.
5. **Secret Manager & Least-Privilege IAM**: Dedicated service accounts (`sentinel-control-plane-sa`, `sentinel-agent-runner-sa`) with strictly scoped roles (`roles/logging.viewer` for Run ID Cloud Logging timelines, bucket-scoped `roles/storage.objectUser` on `sentinel-artifacts-*` for `ai-plan.json` persistence and evidence streaming, plus opt-in conditional `sentinel-tenant-art-*` bucket provisioning via `enable_tenant_bucket_provisioning`). Auto-provisions `sentinel-webhook-signing-secret` and `sentinel-admin-api-key` in Secret Manager with zero plaintext defaults.
6. **Cloud Billing Budget Guardrails**: Automated spend alerts at 50%, 80% (soft-cap downgrade to `SMOKE_ONLY`), and 100% (hard-cap circuit breaker) via Cloud Pub/Sub.

---

## Pre-Flight Prerequisite: Artifact Registry Reader Access

Sentinel distributes official, cryptographically signed container images from its central Google Artifact Registry (`us-central1-docker.pkg.dev/sentinel-saas-prod/sentinel/...`).

Before running `terraform apply`, ensure your customer GCP project's **Cloud Run Service Agent** and **Compute Engine Default Service Account** have been granted `roles/artifactregistry.reader` by Sentinel:

```bash
# 1. Enable Cloud Run API so Google provisions your Cloud Run Service Agent:
gcloud services enable run.googleapis.com --project="<YOUR_GCP_PROJECT_ID>"

# 2. Retrieve your numeric GCP Project Number:
PROJECT_NUMBER=$(gcloud projects describe "<YOUR_GCP_PROJECT_ID>" --format="value(projectNumber)")
echo "Project Number: ${PROJECT_NUMBER}"

# 3. Provide your Project Number to Sentinel support (or run from vendor admin workspace):
#    ./infra/scripts/manage-customer-access.sh grant ${PROJECT_NUMBER}
#    ./infra/scripts/manage-customer-access.sh grant serviceAccount:service-${PROJECT_NUMBER}@serverless-robot-prod.iam.gserviceaccount.com
```

---

## Quickstart Usage

### 1. Minimal Turnkey BYOC Deployment (`examples/basic-byoc`)

Create a `main.tf` in your infrastructure repository. Only `project_id` is required—container images automatically resolve from `sentinel_version`:

```hcl
module "sentinel" {
  source  = "leansoler/sentinel/google"
  version = "~> 0.6"

  project_id                = "acme-sentinel-prod"
  region                    = "us-central1"
  sentinel_version          = "0.6.0" # x-release-please-version
  monthly_budget_amount_usd = 100.0
}

output "control_plane_url" {
  value = module.sentinel.control_plane_url
}
```

Then initialize and apply:

```bash
terraform init
terraform apply
```

### 2. Retrieve Generated Secrets & Open the Operations Dashboard

Sentinel auto-generates both the webhook HMAC secret (`sentinel-webhook-signing-secret`) and Control Plane Admin API key (`sentinel-admin-api-key`) in Secret Manager without exposing plaintext values in Terraform outputs:

```bash
export CONTROL_PLANE_URL="$(terraform output -raw control_plane_url)"
export DASHBOARD_URL="$(terraform output -raw dashboard_url)"
export ADMIN_API_KEY="$(gcloud secrets versions access latest --secret=sentinel-admin-api-key)"
export WEBHOOK_SECRET="$(gcloud secrets versions access latest --secret=sentinel-webhook-signing-secret)"

echo "Open Operations Dashboard: ${DASHBOARD_URL}"
```

### 3. Multi-Tenant Artifact Buckets

Terraform provisions infrastructure only; register and manage tenants and staging applications directly through the embedded `/dashboard` UI after `terraform apply`. To let the Control Plane dynamically provision isolated per-tenant GCS buckets when new Business Unit tenants are created in `/dashboard`, enable `enable_tenant_bucket_provisioning`:

```hcl
module "sentinel" {
  source  = "leansoler/sentinel/google"
  version = "~> 0.2"

  project_id = "acme-sentinel-prod"

  # Optional: Enable conditional IAM for dynamic per-tenant GCS buckets (sentinel-tenant-art-*)
  enable_tenant_bucket_provisioning = true
}
```

### 4. Private VPC Staging with Direct VPC Egress (`examples/vpc-egress`)

To test internal staging web applications hosted inside a private VPC without exposing them to the public internet:

```hcl
module "sentinel" {
  source  = "leansoler/sentinel/google"
  version = "~> 0.1"

  project_id                = "acme-corp-infra"
  region                    = "us-central1"
  sentinel_version          = "0.6.0" # x-release-please-version
  billing_account_id        = "012345-6789AB-CDEF01"
  monthly_budget_amount_usd = 250.0

  # Connect Cloud Run & Agent Runner directly to your private VPC subnet:
  vpc_network_name    = "projects/acme-corp-infra/global/networks/staging-vpc"
  vpc_subnetwork_name = "projects/acme-corp-infra/regions/us-central1/subnetworks/staging-private-subnet"
}
```

---

## Requirements

| Name | Version |
| :--- | :--- |
| `terraform` | `>= 1.5.0` |
| `google` (`hashicorp/google`) | `>= 6.0` |
| `random` (`hashicorp/random`) | `~> 3.6` |

---

## Inputs

| Name | Description | Type | Default | Required |
| :--- | :--- | :--- | :--- | :---: |
| `project_id` | The GCP Project ID where Sentinel runtime resources are provisioned. | `string` | n/a | **yes** |
| `region` | The GCP Region for Cloud Run, Cloud Run Jobs, Firestore, and GCS. | `string` | `"us-central1"` | no |
| `sentinel_version` | Sentinel release version string (e.g. `"0.1.0"`). Automatically sets default image tags. | `string` | `"0.1.0"` | no |
| `monthly_budget_amount_usd` | Monthly maximum spend cap in USD for Sentinel GCP resources. | `number` | `100.0` | no |
| `billing_account_id` | Optional GCP Billing Account ID for Cloud Billing Budget guardrails. | `string` | `null` | no |
| `default_tenant_id` | Default workspace/tenant identifier for single-tenant or default-tenant setups. | `string` | `"default"` | no |
| `default_webhook_secret` | Optional override for GitHub/Jira HMAC-SHA256 webhook signing secret. Auto-generated via `random_password` when `null`. | `string` | `null` | no |
| `manage_webhook_secret_externally` | When `true`, creates only the Secret Manager container so versions can be managed outside Terraform state. | `bool` | `false` | no |
| `control_plane_image` | Optional override for `@sentinel/control-plane` image URI. Defaults to official Artifact Registry image for `sentinel_version`. | `string` | `null` | no |
| `agent_runner_image` | Optional override for `@sentinel/agent-runner` image URI. Defaults to official Artifact Registry image for `sentinel_version`. | `string` | `null` | no |
| `vpc_network_name` | Optional VPC Network name for Direct VPC Egress (internal staging testing). | `string` | `null` | no |
| `vpc_subnetwork_name` | Optional VPC Subnetwork name for Direct VPC Egress. | `string` | `null` | no |
| `enable_dashboard` | Whether to mount the in-band Sentinel Web Dashboard (`/dashboard`) on the Control Plane service. | `bool` | `true` | no |
| `dashboard_public_url` | Optional explicit public HTTPS URL for the Sentinel Dashboard injected as `SENTINEL_DASHBOARD_URL` for PR comment links. Auto-wired to `sentinel-dashboard` in `iam` mode; auto-derived from Cloud Run proxy headers in `api_key` mode when `null`. | `string` | `null` | no |
| `admin_api_key` | Optional override for `SENTINEL_ADMIN_API_KEY`. Auto-generated via `random_password` in Secret Manager when `null`. | `string` | `null` | no |
| `manage_admin_api_key_externally` | When `true`, creates only the Secret Manager container for `sentinel-admin-api-key` so versions can be managed outside Terraform state. | `bool` | `false` | no |
| `enable_tenant_bucket_provisioning` | When `true`, grants `control_plane_sa` conditional project-level `roles/storage.admin` and `roles/storage.objectUser` scoped strictly to `sentinel-tenant-art-*` buckets. | `bool` | `false` | no |
| `github_token_secret_id` | Optional Secret Manager secret ID (e.g. `"sentinel-github-token"`) mounted as `SENTINEL_GITHUB_TOKEN` on `sentinel-control-plane` for real GitHub PR comments and issue lookups. | `string` | `null` | no |
| `github_token_secret_version` | Secret Manager version for `github_token_secret_id`. | `string` | `"latest"` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `control_plane_url` | Public HTTPS URI of the Sentinel Control Plane Cloud Run service. |
| `dashboard_url` | Public HTTPS URL of the embedded Operations Dashboard (`/dashboard`), or `null` when disabled. |
| `agent_runner_job_name` | Name of the provisioned Cloud Run Job for browser agent workers. |
| `artifacts_bucket_name` | Name of the provisioned GCS bucket with 7d/30d retention lifecycle policies. |
| `budget_alerts_pubsub_topic` | Pub/Sub topic ID receiving Cloud Billing Budget alerts at 50%, 80%, and 100%. |
| `control_plane_service_account_email` | Email of the Sentinel Control Plane service account (`sentinel-control-plane-sa@...`). |
| `agent_runner_service_account_email` | Email of the Sentinel Agent Runner service account (`sentinel-agent-runner-sa@...`). |
| `sentinel_version` | Sentinel component release version deployed in this environment. |
| `control_plane_image` | Resolved container image URI deployed for the Sentinel Control Plane service. |
| `agent_runner_image` | Resolved container image URI deployed for the Sentinel Agent Runner job. |
| `webhook_signing_secret_id` | Secret Manager secret ID storing the default webhook HMAC signing secret. |
| `admin_api_key_secret_id` | Secret Manager secret ID storing the Sentinel Admin API key (`SENTINEL_ADMIN_API_KEY`). |

---

## Changelog & Releases

See [`CHANGELOG.md`](./CHANGELOG.md) for the automated release history of this Terraform module, or browse the [GitHub Releases](https://github.com/leansoler/terraform-google-sentinel/releases).

### Maintainer Release & Terraform Registry Sync

Releases are automated via [Google Release Please](.github/workflows/release-please.yml) and published automatically to the public HashiCorp Terraform Registry ([`leansoler/sentinel/google`](https://registry.terraform.io/modules/leansoler/sentinel/google)). Two repository settings are required for zero-touch Registry synchronization:

1. **Dedicated `RELEASE_PLEASE_TOKEN` Repository Secret**:
   - **Why**: GitHub suppresses downstream workflow triggers and event chains created by the default `secrets.GITHUB_TOKEN`. The `release-please` workflow strictly requires `secrets.RELEASE_PLEASE_TOKEN` (and fails fast if unset) so Release PRs trigger CI validation and published `vX.Y.Z` tags reliably trigger downstream automation.
   - **Required Permissions** (Fine-Grained PAT scoped strictly to `leansoler/terraform-google-sentinel`, or an equivalent GitHub App installation token):
     - **Contents**: `Read and write` (creates Release PR commits, `vX.Y.Z` tags, and GitHub Releases)
     - **Pull requests**: `Read and write` (opens and updates Release Please PRs)
     - **Metadata**: `Read-only` (required by GitHub for fine-grained PATs)
   - **Setup & Rotation**:
     ```bash
     # Configure or rotate the secret via GitHub CLI:
     gh secret set RELEASE_PLEASE_TOKEN -R leansoler/terraform-google-sentinel
     ```
     Rotate the fine-grained PAT before its expiration date by generating a new token with the same permissions and re-running `gh secret set RELEASE_PLEASE_TOKEN` (or updating **Settings → Secrets and variables → Actions**).

2. **Terraform Registry Webhook (`registry.terraform.io`)**:
   - Confirm under **Settings → Webhooks** in `leansoler/terraform-google-sentinel` that an active `registry.terraform.io` webhook is registered and returns `200 OK` on recent tag/release deliveries.
   - If the webhook is missing or failing, sign in to the [Terraform Registry module page](https://registry.terraform.io/modules/leansoler/sentinel/google) and click **Manage Module → Resync Module** once to re-register the webhook and ingest any missed tags.
   - Verify published versions via the Registry API:
     ```bash
     curl -s https://registry.terraform.io/v1/modules/leansoler/sentinel/google/versions \
       | jq '.modules[0].versions | map(.version)'
     ```

---

## License

Distributed under the Apache License 2.0. See [LICENSE](LICENSE) for details.
