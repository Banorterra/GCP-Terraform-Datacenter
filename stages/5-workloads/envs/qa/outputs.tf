# Stage 5 outputs. Nothing downstream consumes them yet; they are there for ops debugging and for the
# Sprint 4 gate test (mig_group_name of the prod app).

output "mig_group_names" {
  description = "MIG name per app."
  value       = { for k, m in module.app : k => m.mig_group_name }
}

output "mig_service_accounts" {
  description = "MIG service account per app."
  value       = { for k, m in module.app : k => m.mig_service_account }
}

output "gke_cluster_ids" {
  description = "GKE cluster ID per app (null when disabled)."
  value       = { for k, m in module.app : k => m.gke_cluster_id }
}

output "gke_cluster_endpoints" {
  description = "GKE endpoints per app."
  value       = { for k, m in module.app : k => m.gke_cluster_endpoint }
  sensitive   = true
}

output "sql_instance_names" {
  description = "Cloud SQL instance name per app."
  value       = { for k, m in module.app : k => m.sql_instance_name }
}

output "sql_private_ips" {
  description = "Cloud SQL private IP per app."
  value       = { for k, m in module.app : k => m.sql_private_ip }
}

output "sql_replicas" {
  description = "Cloud SQL DR replica name per app."
  value       = { for k, m in module.app : k => m.sql_replica_name }
}

output "bucket_names" {
  description = "Bucket names per app."
  value       = { for k, m in module.app : k => m.bucket_names }
}
