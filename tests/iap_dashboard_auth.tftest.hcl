# ==============================================================================
# Terraform Module Unit Tests — Direct Cloud Run IAP Dashboard Auth (#277 PR 3)
# ==============================================================================
# Verifies that `dashboard_auth_mode = "iap"` provisions a scale-to-zero
# `sentinel-dashboard` service with `iap_enabled = true`, enables
# `iap.googleapis.com`, injects `SENTINEL_IAP_AUDIENCE`, grants the IAP Service
# Agent `roles/run.invoker`, and binds `roles/iap.httpsResourceAccessor` strictly
# to `dashboard_authorized_members`.
# ==============================================================================

mock_provider "google" {}
mock_provider "random" {}

variables {
  project_id = "sentinel-test-project"
  region     = "us-central1"
}

run "plan_iap_dashboard_mode" {
  command = plan

  variables {
    dashboard_auth_mode          = "iap"
    dashboard_authorized_members = ["user:alice@company.com", "group:qa@company.com"]
  }

  assert {
    condition     = length(google_project_service.iap) == 1
    error_message = "iap.googleapis.com must be enabled when dashboard_auth_mode = 'iap'."
  }

  assert {
    condition     = length(google_cloud_run_v2_service.dashboard) == 1
    error_message = "sentinel-dashboard must be provisioned when dashboard_auth_mode = 'iap'."
  }

  assert {
    condition     = google_cloud_run_v2_service.dashboard[0].iap_enabled == true
    error_message = "sentinel-dashboard must set iap_enabled = true in iap mode."
  }

  assert {
    condition = one([
      for e in google_cloud_run_v2_service.dashboard[0].template[0].containers[0].env :
      e.value if e.name == "SENTINEL_CLOUD_AUTH_MODE"
    ]) == "iap"
    error_message = "SENTINEL_CLOUD_AUTH_MODE must be 'iap' on sentinel-dashboard."
  }

  assert {
    condition = contains(
      [for e in google_cloud_run_v2_service.dashboard[0].template[0].containers[0].env : e.name],
      "SENTINEL_IAP_AUDIENCE"
    )
    error_message = "SENTINEL_IAP_AUDIENCE must be injected on sentinel-dashboard in iap mode."
  }

  assert {
    condition     = length(google_cloud_run_v2_service_iam_member.dashboard_iap_service_agent_invoker) == 1
    error_message = "IAP Service Agent must be granted roles/run.invoker on sentinel-dashboard."
  }

  assert {
    condition     = length(google_iap_web_cloud_run_service_iam_member.dashboard_iap_accessors) == 2
    error_message = "Each member in dashboard_authorized_members must receive roles/iap.httpsResourceAccessor."
  }

  assert {
    condition     = length(google_cloud_run_service_iam_member.dashboard_iam_invokers) == 0
    error_message = "Direct user roles/run.invoker bindings must NOT be created in iap mode."
  }

  assert {
    condition = one([
      for e in google_cloud_run_v2_service.control_plane.template[0].containers[0].env :
      e.value if e.name == "SENTINEL_ENABLE_DASHBOARD"
    ]) == "false"
    error_message = "sentinel-control-plane must disable the in-band dashboard in iap mode."
  }
}

run "plan_default_dashboard_auth_mode_is_iam" {
  command = plan

  assert {
    condition     = length(google_cloud_run_v2_service.dashboard) == 1
    error_message = "Default dashboard_auth_mode ('iam') must provision sentinel-dashboard."
  }

  assert {
    condition     = google_cloud_run_v2_service.dashboard[0].iap_enabled == null
    error_message = "Default 'iam' mode must leave iap_enabled unset."
  }

  assert {
    condition = one([
      for e in google_cloud_run_v2_service.dashboard[0].template[0].containers[0].env :
      e.value if e.name == "SENTINEL_CLOUD_AUTH_MODE"
    ]) == "iam"
    error_message = "Default SENTINEL_CLOUD_AUTH_MODE must be 'iam'."
  }
}

run "plan_iam_dashboard_mode_keeps_iap_disabled" {
  command = plan

  variables {
    dashboard_auth_mode          = "iam"
    dashboard_authorized_members = ["user:alice@company.com"]
  }

  assert {
    condition     = length(google_project_service.iap) == 0
    error_message = "iap.googleapis.com must NOT be enabled in iam mode."
  }

  assert {
    condition     = length(google_cloud_run_v2_service.dashboard) == 1
    error_message = "sentinel-dashboard must still be provisioned in iam mode."
  }

  assert {
    condition     = google_cloud_run_v2_service.dashboard[0].iap_enabled == null
    error_message = "iap_enabled must remain unset in iam mode."
  }

  assert {
    condition     = length(google_cloud_run_service_iam_member.dashboard_iam_invokers) == 1
    error_message = "roles/run.invoker must be granted to dashboard_authorized_members in iam mode."
  }

  assert {
    condition     = length(google_iap_web_cloud_run_service_iam_member.dashboard_iap_accessors) == 0
    error_message = "IAP accessor bindings must NOT be created in iam mode."
  }
}
