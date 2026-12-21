# ==============================================================================
# Sentinel Runtime Module — Variable Definitions
# ==============================================================================
# Official HashiCorp Terraform Registry Module: leansoler/sentinel/google
# ==============================================================================

variable "project_id" {
  description = "The GCP Project ID where Sentinel runtime resources are provisioned."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{4,28}[a-z0-9]$", var.project_id))
    error_message = "Invalid project_id: must be a valid GCP Project ID (6-30 lowercase letters, digits, or hyphens, starting with a letter)."
  }
}

variable "region" {
  description = "The GCP Region for Cloud Run, Cloud Run Jobs, Firestore, and GCS."
  type        = string
  default     = "us-central1"
}

variable "billing_account_id" {
  description = "The GCP Billing Account ID for Cloud Billing Budget guardrails. Optional if budget alerts are not managed via this stack."
  type        = string
  default     = null
}

variable "monthly_budget_amount_usd" {
  description = "Monthly maximum spend cap in USD for Sentinel GCP resources."
  type        = number
  default     = 100.0

  validation {
    condition     = var.monthly_budget_amount_usd > 0
    error_message = "monthly_budget_amount_usd must be a positive number greater than 0."
  }
}

variable "sentinel_version" {
  description = "Sentinel release version string (e.g. 0.1.0). Automatically determines default Artifact Registry image tags when control_plane_image or agent_runner_image are omitted."
  type        = string
  default     = "0.7.0" # x-release-please-version
}

variable "control_plane_image" {
  description = "Optional container image URI override for @sentinel/control-plane service. Defaults to us-central1-docker.pkg.dev/sentinel-saas-prod/sentinel/control-plane:v<sentinel_version>. Note: Customer GCP project requires roles/artifactregistry.reader on Sentinel's Artifact Registry (via ./infra/scripts/manage-customer-access.sh grant <PROJECT_NUMBER>)."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.control_plane_image == null || can(regex("^[a-z0-9._/-]+(:[a-zA-Z0-9._-]+|@sha256:[a-f0-9]{64})?$", var.control_plane_image))
    error_message = "Invalid control_plane_image URI format. Ensure a valid OCI image reference is provided and that your GCP Cloud Run Service Agent has roles/artifactregistry.reader permissions (contact Sentinel support or run ./infra/scripts/manage-customer-access.sh grant <PROJECT_NUMBER>)."
  }
}

variable "agent_runner_image" {
  description = "Optional container image URI override for @sentinel/agent-runner Cloud Run Job. Defaults to us-central1-docker.pkg.dev/sentinel-saas-prod/sentinel/agent-runner:v<sentinel_version>. Note: Customer GCP project requires roles/artifactregistry.reader on Sentinel's Artifact Registry (via ./infra/scripts/manage-customer-access.sh grant <PROJECT_NUMBER>)."
  type        = string
  default     = null
  nullable    = true

  validation {
    condition     = var.agent_runner_image == null || can(regex("^[a-z0-9._/-]+(:[a-zA-Z0-9._-]+|@sha256:[a-f0-9]{64})?$", var.agent_runner_image))
    error_message = "Invalid agent_runner_image URI format. Ensure a valid OCI image reference is provided and that your GCP Cloud Run Service Agent has roles/artifactregistry.reader permissions (contact Sentinel support or run ./infra/scripts/manage-customer-access.sh grant <PROJECT_NUMBER>)."
  }
}

variable "agent_runner_timeout_seconds" {
  description = "Hard execution timeout in seconds for the @sentinel/agent-runner Cloud Run Job (default 600s = 10 min, range 300–1800s). Also injected as SENTINEL_JOB_TIMEOUT_SECONDS so the runner can trigger graceful deadline wrap-up and partial PR reporting before container termination (leansoler/sentinel#328)."
  type        = number
  default     = 600

  validation {
    condition     = var.agent_runner_timeout_seconds >= 300 && var.agent_runner_timeout_seconds <= 1800
    error_message = "agent_runner_timeout_seconds must be between 300 and 1800 seconds."
  }
}

variable "default_tenant_id" {
  description = "Default tenant identifier for single-tenant or default-tenant setups."
  type        = string
  default     = "default"
}

variable "default_webhook_secret" {
  description = "Optional override for GitHub/Jira HMAC-SHA256 webhook signing secret. When null, Sentinel auto-provisions a cryptographically random secret in Secret Manager."
  type        = string
  sensitive   = true
  default     = null
  nullable    = true
}

variable "manage_webhook_secret_externally" {
  description = "When true, Terraform provisions only the Secret Manager secret container and expects secret versions to be managed outside Terraform state (e.g. via sentinel init or gcloud)."
  type        = bool
  default     = false
}

variable "vpc_network_name" {
  description = "Optional VPC Network name for Direct VPC Egress (internal staging testing)."
  type        = string
  default     = null
}

variable "vpc_subnetwork_name" {
  description = "Optional VPC Subnetwork name for Direct VPC Egress."
  type        = string
  default     = null
}

variable "enable_dashboard" {
  description = "Whether to mount the in-band Sentinel Web Dashboard on the Control Plane Cloud Run service."
  type        = bool
  default     = true
}

variable "dashboard_public_url" {
  description = "Optional explicit public HTTPS URL for the Sentinel Dashboard (e.g. https://qa.example.com/dashboard) injected as SENTINEL_DASHBOARD_URL for PR comment deep-links. In IAM mode, defaults automatically to the provisioned sentinel-dashboard Cloud Run URL; in api_key mode, Control Plane auto-derives the BYOC URL from incoming proxy headers when null."
  type        = string
  default     = null
}

variable "admin_api_key" {
  description = "Optional override for the Sentinel Control Plane Admin API key (SENTINEL_ADMIN_API_KEY). When null, Sentinel auto-provisions a cryptographically random key in Secret Manager."
  type        = string
  sensitive   = true
  default     = null
  nullable    = true
}

variable "manage_admin_api_key_externally" {
  description = "When true, Terraform provisions only the Secret Manager secret container for SENTINEL_ADMIN_API_KEY and expects secret versions to be managed outside Terraform state (e.g. via gcloud)."
  type        = bool
  default     = false
}

variable "enable_tenant_bucket_provisioning" {
  description = "When true, grants Control Plane conditional project-level permissions to dynamically create and read sentinel-tenant-art-* GCS buckets for multi-tenant isolation."
  type        = bool
  default     = false
}

variable "dashboard_auth_mode" {
  description = "Authentication mode for the Sentinel Operations Dashboard: 'iam' (default — dedicated private scale-to-zero sentinel-dashboard Cloud Run service gated by roles/run.invoker, $0/mo idle), 'iap' (Direct Cloud Run IAP gated by roles/iap.httpsResourceAccessor, $0/mo idle), or 'api_key' (legacy opt-in in-band dashboard on sentinel-control-plane)."
  type        = string
  default     = "iam"

  validation {
    condition     = contains(["api_key", "iam", "iap"], var.dashboard_auth_mode)
    error_message = "dashboard_auth_mode must be one of: api_key, iam, iap."
  }
}

variable "dashboard_authorized_members" {
  description = "List of GCP IAM principals granted roles/run.invoker ('iam' mode) or roles/iap.httpsResourceAccessor ('iap' mode) on the private sentinel-dashboard service (e.g. ['user:alice@company.com', 'group:qa-team@company.com'])."
  type        = list(string)
  default     = []
}

variable "rbac_mappings_json" {
  description = "Optional JSON object mapping lowercase user emails, @domains, or '*' to 'admin' or 'tenant:<tenantId>' (SENTINEL_RBAC_MAPPINGS_JSON). When omitted in iam/iap mode, GCP-authorized users default to admin."
  type        = string
  default     = null
  nullable    = true
}

variable "github_token_secret_id" {
  description = "Optional Secret Manager secret ID (e.g. 'sentinel-github-token') mounted into sentinel-control-plane as SENTINEL_GITHUB_TOKEN for posting real GitHub PR reports and fetching linked GitHub issues."
  type        = string
  default     = null
  nullable    = true
}

variable "github_token_secret_version" {
  description = "Secret Manager version for github_token_secret_id (defaults to 'latest')."
  type        = string
  default     = "latest"
}
