output "policy_id" {
  description = "Security policy ID, for google_compute_backend_service.security_policy."
  value       = google_compute_security_policy.this.id
}

output "policy_name" {
  description = "Security policy name."
  value       = google_compute_security_policy.this.name
}
