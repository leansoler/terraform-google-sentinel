# ==============================================================================
# Private Scale-to-Zero Operations Dashboard Service ($0/mo Idle)
# ==============================================================================
# Provisioned when `dashboard_auth_mode` is "iam" or "iap" using the EXACT same
# container image as `sentinel-control-plane`. Keeping human dashboard access on
# a dedicated private Cloud Run service (`NO allUsers`) lets GCP enforce
# Direct Cloud Run IAP (`roles/iap.httpsResourceAccessor`) or Cloud Run IAM
# (`roles/run.invoker`) natively at the edge without touching webhooks, Pub/Sub,
# or Agent Runner callbacks.
# ==============================================================================

locals {
  enable_private_dashboard_service = var.enable_dashboard && var.dashboard_auth_mode != "api_key"
}

resource "google_cloud_run_v2_service" "dashboard" {
  count               = local.enable_private_dashboard_service ? 1 : 0
  provider            = google-beta
  project             = var.project_id
  name                = "sentinel-dashboard"
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  launch_stage        = var.dashboard_auth_mode == "iap" ? "BETA" : "GA"
  iap_enabled         = var.dashboard_auth_mode == "iap"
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

      env {
        name  = "SENTINEL_IAP_AUDIENCE"
        value = var.dashboard_auth_mode == "iap" ? "/projects/${data.google_project.current.number}/locations/${var.region}/services/sentinel-dashboard" : ""
      }

      env {
        name  = "SENTINEL_RBAC_MAPPINGS_JSON"
        value = coalesce(var.rbac_mappings_json, "")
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
    google_firestore_database.default,
    google_project_iam_member.control_plane_datastore,
  ]

  lifecycle {
    ignore_changes = [
      client,
      client_version,
      template[0].containers[0].image,
    ]
  }
}

# IAM Mode: grant roles/run.invoker to authorized team members (accessed via `sentinel dashboard --proxy`)
resource "google_cloud_run_service_iam_member" "dashboard_iam_invokers" {
  for_each = local.enable_private_dashboard_service && var.dashboard_auth_mode == "iam" ? toset(var.dashboard_authorized_members) : toset([])
  project  = var.project_id
  service  = google_cloud_run_v2_service.dashboard[0].name
  location = var.region
  role     = "roles/run.invoker"
  member   = each.value
}

# Direct Cloud Run IAP Mode: grant roles/iap.httpsResourceAccessor to authorized team members (direct browser login)
resource "google_iap_web_cloud_run_service_iam_member" "dashboard_iap_accessors" {
  for_each               = local.enable_private_dashboard_service && var.dashboard_auth_mode == "iap" ? toset(var.dashboard_authorized_members) : toset([])
  provider               = google-beta
  project                = var.project_id
  location               = var.region
  cloud_run_service_name = google_cloud_run_v2_service.dashboard[0].name
  role                   = "roles/iap.httpsResourceAccessor"
  member                 = each.value
}
