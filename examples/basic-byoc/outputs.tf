output "control_plane_url" {
  description = "Public HTTPS URL of the Sentinel Control Plane."
  value       = module.sentinel.control_plane_url
}

output "dashboard_url" {
  description = "Public HTTPS URL of the Sentinel Operations Dashboard."
  value       = module.sentinel.dashboard_url
}

output "admin_api_key_secret_id" {
  description = "Secret Manager secret ID storing SENTINEL_ADMIN_API_KEY."
  value       = module.sentinel.admin_api_key_secret_id
}

output "artifacts_bucket_name" {
  description = "GCS bucket storing Playwright traces, videos, and screenshots."
  value       = module.sentinel.artifacts_bucket_name
}
