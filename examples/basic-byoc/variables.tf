variable "project_id" {
  description = "Customer GCP Project ID where Sentinel is deployed."
  type        = string
}

variable "region" {
  description = "GCP Region for Cloud Run, Firestore, and GCS."
  type        = string
  default     = "us-central1"
}

variable "sentinel_version" {
  description = "Sentinel release version (automatically selects matching Artifact Registry images)."
  type        = string
  default     = "0.3.1" # x-release-please-version
}

variable "monthly_budget_amount_usd" {
  description = "Monthly spend guardrail in USD."
  type        = number
  default     = 100.0
}

variable "enable_dashboard" {
  description = "Enable the embedded /dashboard UI on Control Plane."
  type        = bool
  default     = true
}
