# ==============================================================================
# Sentinel Runtime Module — Provider Requirements & Version Constraints
# ==============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = ">= 6.31.0"
    }
    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 6.31.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}
