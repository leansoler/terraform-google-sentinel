# ==============================================================================
# Terraform Module Unit Tests — Null-Safe Optional Inputs (leansoler/sentinel#319)
# ==============================================================================
# Verifies that `terraform plan` evaluates optional nullable string variables
# (`dashboard_public_url`, `github_token_secret_id`) cleanly without raising
# `Invalid function argument` on `trimspace(null)` across null, whitespace, and
# explicit values.
# ==============================================================================

mock_provider "google" {}
mock_provider "random" {}

variables {
  project_id          = "sentinel-test-project"
  dashboard_auth_mode = "api_key"
}

run "plan_with_null_optional_inputs" {
  command = plan

  variables {
    dashboard_public_url   = null
    github_token_secret_id = null
  }

  assert {
    condition = !contains(
      [for e in google_cloud_run_v2_service.control_plane.template[0].containers[0].env : e.name],
      "SENTINEL_DASHBOARD_URL"
    )
    error_message = "SENTINEL_DASHBOARD_URL must be omitted in api_key mode when dashboard_public_url is null."
  }

  assert {
    condition = !contains(
      [for e in google_cloud_run_v2_service.control_plane.template[0].containers[0].env : e.name],
      "SENTINEL_GITHUB_TOKEN"
    )
    error_message = "SENTINEL_GITHUB_TOKEN must be omitted when github_token_secret_id is null."
  }
}

run "plan_with_whitespace_optional_inputs" {
  command = plan

  variables {
    dashboard_public_url   = "   "
    github_token_secret_id = "   "
  }

  assert {
    condition = !contains(
      [for e in google_cloud_run_v2_service.control_plane.template[0].containers[0].env : e.name],
      "SENTINEL_DASHBOARD_URL"
    )
    error_message = "SENTINEL_DASHBOARD_URL must be omitted when dashboard_public_url is whitespace-only."
  }

  assert {
    condition = !contains(
      [for e in google_cloud_run_v2_service.control_plane.template[0].containers[0].env : e.name],
      "SENTINEL_GITHUB_TOKEN"
    )
    error_message = "SENTINEL_GITHUB_TOKEN must be omitted when github_token_secret_id is whitespace-only."
  }
}

run "plan_with_explicit_optional_inputs" {
  command = plan

  variables {
    dashboard_public_url   = "  https://qa.onlycumbres.com/dashboard  "
    github_token_secret_id = "  sentinel-github-token  "
  }

  assert {
    condition = one([
      for e in google_cloud_run_v2_service.control_plane.template[0].containers[0].env :
      e.value if e.name == "SENTINEL_DASHBOARD_URL"
    ]) == "https://qa.onlycumbres.com/dashboard"
    error_message = "SENTINEL_DASHBOARD_URL must be set to the trimmed dashboard_public_url."
  }

  assert {
    condition = one([
      for e in google_cloud_run_v2_service.control_plane.template[0].containers[0].env :
      e.value_source[0].secret_key_ref[0].secret if e.name == "SENTINEL_GITHUB_TOKEN"
    ]) == "sentinel-github-token"
    error_message = "SENTINEL_GITHUB_TOKEN must mount the trimmed github_token_secret_id."
  }
}
