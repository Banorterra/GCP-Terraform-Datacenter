# Non-secret values for stage 4 envs/prod, committed so GitHub Actions uses them.
# org_id, billing_account, state_bucket and environment (prod) come from the pipeline (TF_VAR_*).

project_prefix = "bnt"

# Seed project of stage 0 (output seed_project_id), home of the pipeline service accounts.
pipeline_sa_project_id = "bnt-b-seed-5d99"

labels = {
  owner       = "equipo6"
  cost_center = "ti-001"
}

# Hervey's account (ADR 0007): it pays for qa-net-host and prod-net-host and has one slot left for this project.
app_billing_account = "01A46D-1B8185-99D2B1"

# One application project (bnt-prod-app-xxxx). Its APIs are the ones the stage 5 components use.
apps = {
  app = {
    apis = [
      "container.googleapis.com",           # GKE
      "sqladmin.googleapis.com",            # Cloud SQL
      "servicenetworking.googleapis.com",   # private IP for Cloud SQL, Filestore, Memorystore
      "storage.googleapis.com",             # Cloud Storage
      "file.googleapis.com",                # Filestore
      "redis.googleapis.com",               # Memorystore
      "run.googleapis.com",                 # Cloud Run
      "backupdr.googleapis.com",            # Backup and DR Service
      "binaryauthorization.googleapis.com", # Binary Authorization for GKE
      "cloudkms.googleapis.com",            # CMEK
      "monitoring.googleapis.com",
      "logging.googleapis.com",
      "iam.googleapis.com",
    ]
    viewer_groups = ["grp-devops@banorterra.com"]
  }
}
