# ==============================================================================
# Private Scale-to-Zero Operations Dashboard Service (IAM & IAP Modes — $0/mo Idle)
# ==============================================================================
# Provisioned when `dashboard_auth_mode` is `"iam"` or `"iap"` using the exact
# same container image as `sentinel-control-plane` (12-Factor single immutable artifact).
#
# Security & Least-Privilege Properties:
# - NO `allUsers` invoker: Google's edge enforces either `roles/run.invoker` (`iam`,
#   accessed via `sentinel dashboard --proxy`) or Direct Cloud Run IAP
#   `roles/iap.httpsResourceAccessor` (`iap`, accessed directly via HTTPS browser login).
# - Webhook signing secrets are NOT mounted on `sentinel-dashboard`.
# - Public `sentinel-control-plane` sets `SENTINEL_ENABLE_DASHBOARD = false`
#   and remains unchanged for webhooks, Pub/Sub, and Agent Runner callbacks.
# ==============================================================================

locals {
  enable_private_iam_dashboard = var.enable_dashboard && var.dashboard_auth_mode == "iam"
  enable_direct_iap_dashboard  = var.enable_dashboard && var.dashboard_auth_mode == "iap"
  enable_private_dashboard     = local.enable_private_iam_dashboard || local.enable_direct_iap_dashboard
}

# Enable the Identity-Aware Proxy API only when `dashboard_auth_mode = "iap"`
resource "google_project_service" "iap" {
  count              = local.enable_direct_iap_dashboard ? 1 : 0
  project            = var.project_id
  service            = "iap.googleapis.com"
  disable_on_destroy = false
}

resource "google_cloud_run_v2_service" "dashboard" {
  count               = local.enable_private_dashboard ? 1 : 0
  project             = var.project_id
  name                = "sentinel-dashboard"
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  iap_enabled         = local.enable_direct_iap_dashboard ? true : null
  deletion_protection = false

  labels = {
    "sentinel-version"          = replace(var.sentinel_version, ".", "-")
    "app-kubernetes-io-version" = replace(var.sentinel_version, ".", "-")
  }

  template {
    service_account = google_service_account.control_plane_sa.email

    scaling {
      min_instance_count = 0
      max_instance_count = 5
    }

    containers {
      image = local.effective_control_plane_image

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
      }

      ports {
        container_port = 8080
      }

      env {
        name  = "SENTINEL_GCP_PROJECT_ID"
        value = var.project_id
      }

      env {
        name  = "SENTINEL_GCP_REGION"
        value = var.region
      }

      env {
        name  = "SENTINEL_DEFAULT_TENANT_ID"
        value = var.default_tenant_id
      }

      env {
        name  = "SENTINEL_VERSION"
        value = var.sentinel_version
      }

      env {
        name  = "SENTINEL_ARTIFACTS_BUCKET"
        value = google_storage_bucket.artifacts.name
      }

      env {
        name  = "SENTINEL_AGENT_RUNNER_JOB_NAME"
        value = "sentinel-agent-runner"
      }

      env {
        name  = "SENTINEL_CONTROL_PLANE_SERVICE_NAME"
        value = "sentinel-control-plane"
      }

      env {
        name  = "SENTINEL_ENABLE_DASHBOARD"
        value = "true"
      }

      env {
        name  = "SENTINEL_CLOUD_AUTH_MODE"
        value = var.dashboard_auth_mode
      }

      dynamic "env" {
        for_each = local.enable_direct_iap_dashboard ? [
          "/projects/${data.google_project.current.number}/locations/${var.region}/services/sentinel-dashboard"
        ] : []
        content {
          name  = "SENTINEL_IAP_AUDIENCE"
          value = env.value
        }
      }

      env {
        name  = "SENTINEL_RBAC_MAPPINGS_JSON"
        value = var.rbac_mappings_json != null ? var.rbac_mappings_json : ""
      }

      startup_probe {
        http_get {
          path = "/healthz"
          port = 8080
        }
        initial_delay_seconds = 2
        period_seconds        = 5
        failure_threshold     = 3
      }
    }
  }

  depends_on = [
    google_project_service.enabled_services,
    google_project_service.iap,
    google_firestore_database.default,
    google_project_iam_member.control_plane_datastore,
  ]

  # Track container image changes so bumping `sentinel_version` rolls out the new Dashboard image.
  # Only ignore Cloud Run metadata (`client`, `client_version`) updated by gcloud/console.
  lifecycle {
    ignore_changes = [
      client,
      client_version,
    ]
  }
}

# IAM Mode: Grant roles/run.invoker strictly to authorized company team members / groups
resource "google_cloud_run_service_iam_member" "dashboard_iam_invokers" {
  for_each = local.enable_private_iam_dashboard ? toset(var.dashboard_authorized_members) : toset([])
  project  = var.project_id
  service  = google_cloud_run_v2_service.dashboard[0].name
  location = var.region
  role     = "roles/run.invoker"
  member   = each.value
}

# IAP Mode: Allow the GCP-managed IAP Service Agent to invoke the Cloud Run service
resource "google_cloud_run_v2_service_iam_member" "dashboard_iap_service_agent_invoker" {
  count    = local.enable_direct_iap_dashboard ? 1 : 0
  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.dashboard[0].name
  role     = "roles/run.invoker"
  member   = "serviceAccount:service-${data.google_project.current.number}@gcp-sa-iap.iam.gserviceaccount.com"
}

# IAP Mode: Grant roles/iap.httpsResourceAccessor strictly to authorized company team members / groups
resource "google_iap_web_cloud_run_service_iam_member" "dashboard_iap_accessors" {
  for_each               = local.enable_direct_iap_dashboard ? toset(var.dashboard_authorized_members) : toset([])
  project                = var.project_id
  location               = var.region
  cloud_run_service_name = google_cloud_run_v2_service.dashboard[0].name
  role                   = "roles/iap.httpsResourceAccessor"
  member                 = each.value
}
