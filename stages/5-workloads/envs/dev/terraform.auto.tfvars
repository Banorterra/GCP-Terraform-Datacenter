# Non-secret values for stage 5 envs/dev. CI passes org_id, billing_account, state_bucket and
# environment (=dev) as TF_VAR_*. Dev is the cheap env: MIG + GCS only, no GKE, no Cloud SQL.

project_prefix = "bnt"

labels = {
  owner       = "equipo6"
  cost_center = "ti-001"
}

apps = {
  app = {
    mig_machine_type = "e2-micro"
    mig_min_replicas = 1
    mig_max_replicas = 1

    enable_gke       = false
    enable_cloud_sql = false

    # Cloud Run with Direct VPC egress; scales to zero, so it costs nothing while idle.
    enable_cloud_run   = true
    cloud_run_invokers = ["group:gcp-organization-admins@banorterra.com", "group:grp-devops@banorterra.com"]

    enable_lb = true # external HTTP load balancer in front of the MIG (HTTP only: no domain yet)
    # No Cloud Armor in dev: dev-app is on the billing account 012B54, whose projects get a Cloud Armor quota of 0
    # (SECURITY_POLICY_RULES). Only prod (billing account 01A46D) has the policy.
    enable_armor = false

    storage_buckets = {
      data = { versioning = true, lifecycle_age_days = 7 }
    }
  }
}
