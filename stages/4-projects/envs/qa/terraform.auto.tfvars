# Non-secret values for stage 4 envs/qa, committed so GitHub Actions uses them.
# org_id, billing_account, state_bucket and environment (qa) come from the pipeline (TF_VAR_*).

project_prefix = "bnt"

# Seed project of stage 0 (output seed_project_id), home of the pipeline service accounts.
pipeline_sa_project_id = "bnt-b-seed-5d99"

labels = {
  owner       = "equipo6"
  cost_center = "ti-001"
}

# null = the main account (TF_VAR_billing_account, Adrián's). It pays for seed and net-hub; its third slot
# is free since the CI/CD project runs without billing (stage 0, var.cicd_billing). Stage 0 already gives
# sa-terraform-projects Billing Account User on it.
app_billing_account = null

# One application project (bnt-qa-app-xxxx). Its APIs are the ones the stage 5 components use.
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
