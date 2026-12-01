# Stage 5 (envs/<env>): the workloads of one environment. Identical main.tf in dev/qa/prod; the differences
# come from terraform.auto.tfvars (which apps, which toggles).
#
# Runs as sa-terraform-workloads. Reads stage 2 (CMEK keys, SQL password secret), stage 3 spoke of this env
# (host project, subnet, DNS, secondary ranges for GKE) and stage 4 (app project IDs) via terraform_remote_state.

data "terraform_remote_state" "security" {
  backend = "gcs"
  config = {
    bucket = var.state_bucket
    prefix = "2-security"
  }
}

data "terraform_remote_state" "network" {
  backend = "gcs"
  config = {
    bucket = var.state_bucket
    prefix = "3-networks/${var.environment}"
  }
}

data "terraform_remote_state" "projects" {
  backend = "gcs"
  config = {
    bucket = var.state_bucket
    prefix = "4-projects/${var.environment}"
  }
}

locals {
  security = data.terraform_remote_state.security.outputs
  network  = data.terraform_remote_state.network.outputs
  projects = data.terraform_remote_state.projects.outputs

  env = var.environment

  cmek_primary = {
    storage = local.security.kms_key_ids.primary["storage"]
    sql     = local.security.kms_key_ids.primary["sql"]
    gke     = local.security.kms_key_ids.primary["gke"]
  }

  cmek_dr = {
    storage = try(local.security.kms_key_ids.dr["storage"], null)
    sql     = try(local.security.kms_key_ids.dr["sql"], null)
    gke     = try(local.security.kms_key_ids.dr["gke"], null)
  }

}

module "app" {
  source   = "../../../../modules/app-workloads"
  for_each = var.apps

  project_id = local.projects.app_project_ids[each.key]
  env        = local.env
  app        = each.key
  prefix     = var.project_prefix

  region    = var.primary_region
  dr_region = var.dr_region

  labels = merge(var.labels, { env = local.env, app = each.key, managed_by = "terraform" })

  host_project_id       = local.network.host_project_id
  network_self_link     = local.network.network_self_link
  subnet_self_link      = local.network.subnet_self_link
  secondary_range_names = local.network.secondary_range_names
  psa_range_name        = local.network.psa_range_name

  service_agents = try(local.projects.app_service_agents[each.key], {})

  cmek_keys    = local.cmek_primary
  cmek_keys_dr = local.cmek_dr

  mig_machine_type = each.value.mig_machine_type
  mig_min_replicas = each.value.mig_min_replicas
  mig_max_replicas = each.value.mig_max_replicas

  enable_gke       = each.value.enable_gke
  gke_regional     = each.value.gke_regional
  gke_machine_type = each.value.gke_machine_type
  gke_min_nodes    = each.value.gke_min_nodes
  gke_max_nodes    = each.value.gke_max_nodes
  gke_master_cidr  = each.value.gke_master_cidr

  enable_cloud_sql          = each.value.enable_cloud_sql
  sql_ha                    = each.value.sql_ha
  sql_tier                  = each.value.sql_tier
  sql_disk_size_gb          = each.value.sql_disk_size_gb
  sql_create_dr_replica     = each.value.sql_create_dr_replica
  sql_admin_password_secret = try(local.security.secret_ids["sql-admin-pass"], null)
  sql_deletion_protection   = each.value.sql_deletion_protection

  storage_buckets = each.value.storage_buckets

  enable_redis    = each.value.enable_redis
  redis_ha        = each.value.redis_ha
  redis_memory_gb = each.value.redis_memory_gb

  enable_filestore      = each.value.enable_filestore
  filestore_capacity_gb = each.value.filestore_capacity_gb

  enable_cloud_run   = each.value.enable_cloud_run
  cloud_run_image    = each.value.cloud_run_image
  cloud_run_invokers = each.value.cloud_run_invokers

  enable_lb                   = each.value.enable_lb
  lb_domains                  = each.value.lb_domains
  enable_armor                = each.value.enable_armor
  armor_rate_limit_per_minute = each.value.armor_rate_limit_per_minute
}

check "env_matches_prefix" {
  assert {
    condition     = contains(["dev", "qa", "prod"], var.environment)
    error_message = "environment must be dev, qa or prod."
  }
}
