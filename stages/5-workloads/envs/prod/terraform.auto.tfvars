# Non-secret values for stage 5 envs/prod. CI passes org_id, billing_account, state_bucket and
# environment (=prod) as TF_VAR_*. prod: MIG + GCS + GKE regional + Cloud SQL HA + DR replica.

project_prefix = "bnt"

labels = {
  owner       = "equipo6"
  cost_center = "ti-001"
}

apps = {
  app = {
    mig_machine_type = "e2-small"
    mig_min_replicas = 2
    mig_max_replicas = 4

    enable_gke       = true
    gke_regional     = true # HA control plane across the 3 zones of northamerica-south1
    gke_machine_type = "e2-standard-2"
    gke_min_nodes    = 1
    gke_max_nodes    = 3
    gke_master_cidr  = "10.40.0.32/28" # 10.40.0.0/24 = GKE control planes, outside on-prem 172.16.0.0/16

    enable_cloud_sql        = true
    sql_ha                  = true # REGIONAL -> synchronous replica in another zone
    sql_tier                = "db-custom-2-7680"
    sql_disk_size_gb        = 20
    sql_create_dr_replica   = true  # async read replica in us-south1
    sql_deletion_protection = false # sandbox: destroy.yml must be able to delete it

    enable_redis = true # Memorystore for Redis, private IP from the PSA range
    redis_ha     = true # STANDARD_HA: standby replica in another zone, automatic failover

    enable_filestore = true # Filestore BASIC_HDD 1 TiB (NFS), private IP from the PSA range

    # Cloud Run with Direct VPC egress; scales to zero, so it costs nothing while idle.
    enable_cloud_run   = true
    cloud_run_invokers = ["group:gcp-organization-admins@banorterra.com", "group:grp-devops@banorterra.com"]

    enable_lb = true # external HTTP load balancer + Cloud Armor in front of the MIG (HTTP only: no domain yet)

    storage_buckets = {
      data    = { versioning = true, lifecycle_age_days = 90 }
      backups = { versioning = true, lifecycle_age_days = 365 }
    }
  }
}
