output "mig_group_id" {
  description = "Regional MIG group ID."
  value       = google_compute_region_instance_group_manager.mig.instance_group
}

output "mig_group_name" {
  description = "Regional MIG name."
  value       = google_compute_region_instance_group_manager.mig.name
}

output "mig_service_account" {
  description = "Service account the MIG VMs run as."
  value       = google_service_account.mig.email
}

output "gke_cluster_id" {
  description = "GKE cluster ID (null when disabled)."
  value       = try(google_container_cluster.app[0].id, null)
}

output "gke_cluster_endpoint" {
  description = "GKE cluster endpoint (null when disabled)."
  value       = try(google_container_cluster.app[0].endpoint, null)
  sensitive   = true
}

output "gke_cluster_location" {
  description = "GKE cluster location (null when disabled)."
  value       = try(google_container_cluster.app[0].location, null)
}

output "gke_node_service_account" {
  description = "Service account the GKE nodes run as (null when disabled)."
  value       = try(google_service_account.gke_nodes[0].email, null)
}

output "sql_instance_name" {
  description = "Cloud SQL instance name (null when disabled)."
  value       = try(google_sql_database_instance.pg[0].name, null)
}

output "sql_instance_connection_name" {
  description = "Cloud SQL instance connection name for the SQL proxy (null when disabled)."
  value       = try(google_sql_database_instance.pg[0].connection_name, null)
}

output "sql_private_ip" {
  description = "Cloud SQL private IP (null when disabled)."
  value       = try(google_sql_database_instance.pg[0].private_ip_address, null)
}

output "sql_replica_name" {
  description = "Cloud SQL DR replica name (null when disabled)."
  value       = try(google_sql_database_instance.pg_replica[0].name, null)
}

output "bucket_names" {
  description = "Bucket name by short key."
  value       = { for k, b in google_storage_bucket.app : k => b.name }
}

output "lb_ip_address" {
  description = "Public IP of the external load balancer (null when disabled)."
  value       = try(module.lb[0].ip_address, null)
}

output "lb_url" {
  description = "URL to test the external load balancer (null when disabled)."
  value       = try(module.lb[0].url, null)
}

output "armor_policy_name" {
  description = "Cloud Armor policy name (null when disabled)."
  value       = try(module.armor[0].policy_name, null)
}

output "redis_host" {
  description = "Private IP of the Memorystore instance (null when disabled)."
  value       = try(google_redis_instance.app[0].host, null)
}

output "filestore_ip" {
  description = "Private IP of the Filestore instance (null when disabled). Mount <ip>:/share."
  value       = try(google_filestore_instance.app[0].networks[0].ip_addresses[0], null)
}

output "cloud_run_url" {
  description = "URL of the Cloud Run service (null when disabled). Needs an identity token."
  value       = try(google_cloud_run_v2_service.app[0].uri, null)
}
