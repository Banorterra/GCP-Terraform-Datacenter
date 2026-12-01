# Inputs for one application's workloads (MIG + GCS + optional GKE + optional Cloud SQL).

variable "project_id" {
  description = "Application project ID (stage 4 output app_project_ids[<app>])."
  type        = string
}

variable "env" {
  description = "Environment name (dev, qa, prod)."
  type        = string

  validation {
    condition     = contains(["dev", "qa", "prod"], var.env)
    error_message = "env must be dev, qa or prod."
  }
}

variable "app" {
  description = "Short application name. Used in resource names (<prefix>-<env>-<app>-<kind>)."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,12}$", var.app))
    error_message = "app must be 2-13 lowercase letters, digits or '-'."
  }
}

variable "prefix" {
  description = "Short company prefix (matches stages 0-4)."
  type        = string
}

variable "region" {
  description = "Primary region for this app's resources."
  type        = string
}

variable "dr_region" {
  description = "DR region (us-south1). Used for Cloud SQL replica in prod and backup buckets."
  type        = string
}

variable "labels" {
  description = "Labels to attach to every resource created here. env/app/managed_by/owner/cost_center enforced by the pipeline."
  type        = map(string)
  default     = {}
}

# ---- Network (from stage 3 spoke of this env) ----

variable "host_project_id" {
  description = "Shared VPC host project of this env (stage 3 spoke output host_project_id)."
  type        = string
}

variable "network_self_link" {
  description = "Self link of the Shared VPC of this env (stage 3 spoke output network_self_link). Used by Cloud SQL for Private Service Access."
  type        = string
}

variable "subnet_self_link" {
  description = "Self link of the primary subnet of this env (stage 3 spoke output subnet_self_link)."
  type        = string
}

variable "psa_range_name" {
  description = "Private Service Access range name reserved by stage 3 spoke (output psa_range_name). Cloud SQL plugs into this range; this module must NOT create its own."
  type        = string
}

variable "secondary_range_names" {
  description = "Names of the subnet's secondary ranges (stage 3 spoke output secondary_range_names: list from keys(secondary_ranges)). When GKE is enabled the list must contain \"pods\" and \"services\" (convention across the repo)."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for n in var.secondary_range_names : can(regex("^[a-z][a-z0-9-]*$", n))])
    error_message = "secondary_range_names entries must be lowercase subnet secondary range names."
  }
}

# ---- Service agents (from stage 4 app project output app_service_agents[<app>]) ----

variable "service_agents" {
  description = "Service agent emails of the project, by service key (compute, container, sqladmin, storage, ...). Granted CMEK + Shared VPC roles here."
  type        = map(string)
  default     = {}
}

# ---- CMEK (from stage 2 kms_key_ids) ----

variable "cmek_keys" {
  description = "CMEK key IDs by purpose: { storage, sql, gke }. Must include the primary-region keys; the Cloud SQL replica in DR uses the DR key passed via cmek_keys_dr."
  type = object({
    storage = string
    sql     = string
    gke     = string
  })
}

variable "cmek_keys_dr" {
  description = "CMEK keys in the DR region. Used for the Cloud SQL replica. null = use the primary-region keys."
  type = object({
    storage = optional(string)
    sql     = optional(string)
    gke     = optional(string)
  })
  default = {}
}

# ---- MIG (always on) ----

variable "mig_machine_type" {
  description = "Machine type for the MIG instance template."
  type        = string
  default     = "e2-small"
}

variable "mig_min_replicas" {
  description = "Minimum replicas for the regional MIG autoscaler."
  type        = number
  default     = 1
}

variable "mig_max_replicas" {
  description = "Maximum replicas for the regional MIG autoscaler."
  type        = number
  default     = 2
}

variable "mig_image" {
  description = "Boot image for the MIG instance template."
  type        = string
  default     = "projects/debian-cloud/global/images/family/debian-12"
}

# ---- GKE (optional) ----

variable "enable_gke" {
  description = "Create a private GKE cluster for this app."
  type        = bool
  default     = false
}

variable "gke_regional" {
  description = "Regional GKE cluster (prod). false = zonal (dev/qa)."
  type        = bool
  default     = false
}

variable "gke_release_channel" {
  description = "GKE release channel."
  type        = string
  default     = "REGULAR"

  validation {
    condition     = contains(["RAPID", "REGULAR", "STABLE"], var.gke_release_channel)
    error_message = "gke_release_channel must be RAPID, REGULAR or STABLE."
  }
}

variable "gke_machine_type" {
  description = "Machine type for GKE node pool."
  type        = string
  default     = "e2-standard-2"
}

variable "gke_min_nodes" {
  description = "Minimum nodes per zone."
  type        = number
  default     = 1
}

variable "gke_max_nodes" {
  description = "Maximum nodes per zone."
  type        = number
  default     = 3
}

variable "gke_master_cidr" {
  description = "Control-plane CIDR (/28). Must not overlap any VPC CIDR nor on-prem (172.16.0.0/16). The plan reserves 10.40.0.0/24 for GKE control planes: dev .0/28, qa .16/28, prod .32/28."
  type        = string
  default     = "10.40.0.0/28"
}

# ---- Cloud SQL (optional) ----

variable "enable_cloud_sql" {
  description = "Create a Cloud SQL Postgres instance for this app."
  type        = bool
  default     = false
}

variable "sql_ha" {
  description = "High availability (regional) Cloud SQL. prod only."
  type        = bool
  default     = false
}

variable "sql_tier" {
  description = "Cloud SQL machine tier."
  type        = string
  default     = "db-f1-micro"
}

variable "sql_disk_size_gb" {
  description = "Cloud SQL disk size in GB."
  type        = number
  default     = 10
}

variable "sql_database_version" {
  description = "Postgres version."
  type        = string
  default     = "POSTGRES_15"
}

variable "sql_create_dr_replica" {
  description = "Create a cross-region read replica in dr_region. prod only."
  type        = bool
  default     = false
}

variable "sql_admin_password_secret" {
  description = "Secret Manager secret ID (projects/<project>/secrets/<name>) with the DB admin password. null = skip setting an admin password (not recommended)."
  type        = string
  default     = null
}

variable "sql_deletion_protection" {
  description = "Prevent accidental Cloud SQL deletion. false in sandbox so destroy.yml works."
  type        = bool
  default     = false
}

# ---- Cloud Storage ----

variable "storage_buckets" {
  description = "Buckets to create in the primary region: short name => { versioning, lifecycle_age_days }. The name becomes <prefix>-<env>-<app>-<key>-<project_number_suffix>."
  type = map(object({
    versioning         = optional(bool, true)
    lifecycle_age_days = optional(number, 30)
  }))
  default = {
    data = {}
  }
}

# ---- External load balancer + Cloud Armor (optional) ----

variable "enable_lb" {
  description = "Create the external HTTP(S) load balancer with Cloud Armor in front of the MIG."
  type        = bool
  default     = false
}

variable "lb_domains" {
  description = "Domains for the managed TLS certificate. Empty = HTTP only (port 80) on the load balancer IP."
  type        = list(string)
  default     = []
}

variable "enable_armor" {
  description = <<-EOT
    Attach a Cloud Armor policy to the load balancer (only with enable_lb). Turn it off where the project has no
    Cloud Armor quota: projects on some billing accounts get SECURITY_POLICY_RULES = 0 and the policy cannot be
    created at all. Without it the load balancer still works, just without rate limiting.
  EOT
  type        = bool
  default     = true
}

variable "armor_owasp_rules" {
  description = <<-EOT
    Cloud Armor preconfigured WAF rules (OWASP CRS), e.g. ["sqli-v33-stable", "xss-v33-stable"]. Empty by default:
    they are "advanced rules", and the projects of the team's billing accounts have a quota of 0
    (SECURITY_POLICY_ADVANCED_RULES_PER_SECURITY_POLICY), so the policy fails to create with any of them.
  EOT
  type        = list(string)
  default     = []
}

variable "armor_rate_limit_per_minute" {
  description = "Requests per minute per client IP before Cloud Armor answers 429. null turns the rate limit off."
  type        = number
  default     = 300
}

# ---- Memorystore for Redis (optional) ----

variable "enable_redis" {
  description = "Create a Memorystore for Redis instance with a private IP (PSA range of stage 3)."
  type        = bool
  default     = false
}

variable "redis_ha" {
  description = "STANDARD_HA (replica in another zone + automatic failover) instead of BASIC (one node)."
  type        = bool
  default     = false
}

variable "redis_memory_gb" {
  description = "Memory of the Redis instance in GB (1 is the minimum)."
  type        = number
  default     = 1
}

variable "enable_filestore" {
  description = "Create a Filestore instance (BASIC_HDD, NFS) with a private IP from the PSA range."
  type        = bool
  default     = false
}

variable "filestore_capacity_gb" {
  description = "Size of the Filestore share in GB. BASIC_HDD starts at 1024."
  type        = number
  default     = 1024

  validation {
    condition     = var.filestore_capacity_gb >= 1024
    error_message = "BASIC_HDD needs at least 1024 GB."
  }
}

variable "enable_cloud_run" {
  description = "Create a Cloud Run service with Direct VPC egress to the subnet of the environment."
  type        = bool
  default     = false
}

variable "cloud_run_image" {
  description = "Container image of the Cloud Run service."
  type        = string
  default     = "us-docker.pkg.dev/cloudrun/container/hello"
}

variable "cloud_run_max_instances" {
  description = "Maximum number of Cloud Run instances (it scales to zero when idle)."
  type        = number
  default     = 2
}

variable "cloud_run_invokers" {
  description = "Members that may call the Cloud Run service (group:..., user:...). allUsers is blocked by org policy."
  type        = list(string)
  default     = []
}
