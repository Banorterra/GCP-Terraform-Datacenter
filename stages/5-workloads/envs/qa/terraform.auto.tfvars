# Non-secret values for stage 5 envs/qa. CI passes org_id, billing_account, state_bucket and
# environment (=qa) as TF_VAR_*. qa: MIG + GCS + GKE zonal + Cloud SQL single-zone (no HA).

project_prefix = "bnt"

labels = {
  owner       = "equipo6"
  cost_center = "ti-001"
}

apps = {
  app = {
    mig_machine_type = "e2-small"
    mig_min_replicas = 1
    mig_max_replicas = 2

    enable_gke       = true
    gke_regional     = false # zonal in qa
    gke_machine_type = "e2-standard-2"
    gke_min_nodes    = 1
    gke_max_nodes    = 2
    gke_master_cidr  = "10.40.0.16/28" # 10.40.0.0/24 = GKE control planes, outside on-prem 172.16.0.0/16

    enable_cloud_sql = true
    sql_ha           = false # no HA in qa
    sql_tier         = "db-f1-micro"
    sql_disk_size_gb = 10

    enable_redis = true  # Memorystore for Redis, private IP from the PSA range
    redis_ha     = false # BASIC: one node

    # Cloud Run with Direct VPC egress; scales to zero, so it costs nothing while idle.
    enable_cloud_run   = true
    cloud_run_invokers = ["group:gcp-organization-admins@banorterra.com", "group:grp-devops@banorterra.com"]

    enable_lb = true # external HTTP load balancer in front of the MIG (HTTP only: no domain yet)
    # No Cloud Armor in qa: qa-app is on the billing account 01C020, whose projects get a Cloud Armor quota of 0
    # (SECURITY_POLICIES, SECURITY_POLICY_RULES). Only prod (billing account 01A46D) has the policy.
    enable_armor = false

    storage_buckets = {
      data = { versioning = true, lifecycle_age_days = 30 }
    }
  }
}
