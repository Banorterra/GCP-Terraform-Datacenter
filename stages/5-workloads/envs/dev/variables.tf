# Stage 5 (envs/<env>) variables. Shared ones (org_id, billing_account, environment, regions, labels,
# state_bucket) come from variables_common.tf.

variable "project_prefix" {
  description = "Short company prefix. Must match stages 0-4."
  type        = string
  default     = "bnt"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{1,2}$", var.project_prefix))
    error_message = "project_prefix must be 2-3 lowercase letters/digits and start with a letter."
  }
}

variable "apps" {
  description = <<-EOT
    Applications of this environment and their per-env workload config. Key = app name (matches
    stage 4 var.apps key). The toggles pick which pieces the module creates (see modules/app-workloads).
  EOT
  type = map(object({
    # MIG
    mig_machine_type = optional(string, "e2-small")
    mig_min_replicas = optional(number, 1)
    mig_max_replicas = optional(number, 2)

    # GKE
    enable_gke       = optional(bool, false)
    gke_regional     = optional(bool, false)
    gke_machine_type = optional(string, "e2-standard-2")
    gke_min_nodes    = optional(number, 1)
    gke_max_nodes    = optional(number, 3)
    gke_master_cidr  = optional(string, "10.40.0.0/28")

    # Cloud SQL
    enable_cloud_sql        = optional(bool, false)
    sql_ha                  = optional(bool, false)
    sql_tier                = optional(string, "db-f1-micro")
    sql_disk_size_gb        = optional(number, 10)
    sql_create_dr_replica   = optional(bool, false)
    sql_deletion_protection = optional(bool, false)

    # Memorystore for Redis
    enable_redis    = optional(bool, false)
    redis_ha        = optional(bool, false)
    redis_memory_gb = optional(number, 1)

    # Filestore (NFS)
    enable_filestore      = optional(bool, false)
    filestore_capacity_gb = optional(number, 1024)

    # Cloud Run
    enable_cloud_run   = optional(bool, false)
    cloud_run_image    = optional(string, "us-docker.pkg.dev/cloudrun/container/hello")
    cloud_run_invokers = optional(list(string), [])

    # External load balancer + Cloud Armor
    enable_lb                   = optional(bool, false)
    lb_domains                  = optional(list(string), [])
    enable_armor                = optional(bool, true)
    armor_rate_limit_per_minute = optional(number, 300)

    # Cloud Storage
    storage_buckets = optional(map(object({
      versioning         = optional(bool, true)
      lifecycle_age_days = optional(number, 30)
    })), { data = {} })
  }))
}
