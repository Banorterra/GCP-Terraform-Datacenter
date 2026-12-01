output "ip_address" {
  description = "Public IP of the load balancer. Point the domains' DNS A records here when using HTTPS."
  value       = google_compute_global_address.this.address
}

output "url" {
  description = "URL to test the load balancer."
  value       = length(var.domains) > 0 ? "https://${var.domains[0]}" : "http://${google_compute_global_address.this.address}"
}

output "backend_service_id" {
  description = "Backend service ID."
  value       = google_compute_backend_service.this.id
}
