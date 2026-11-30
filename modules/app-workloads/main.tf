# Module app-workloads: everything that runs code for one application (MIG, GKE, Cloud SQL, GCS).
# Lives in its application service project (stage 4); joins the Shared VPC of its environment (stage 3).
# CMEK keys come from stage 2.
#
# Toggle-driven: all envs call the same module; dev disables GKE and Cloud SQL, qa enables both without HA,
# prod enables both with HA + DR replica.

locals {
  name           = "${var.prefix}-${var.env}-${var.app}"
  zone           = "${var.region}-a" # single-zone resources land here
  dr_region_eff  = var.dr_region
  storage_key_dr = coalesce(lookup(var.cmek_keys_dr, "storage", null), var.cmek_keys.storage)
  sql_key_dr     = coalesce(lookup(var.cmek_keys_dr, "sql", null), var.cmek_keys.sql)
}

# Read the project to know its number (for service agent emails that need the number, not the ID).
data "google_project" "this" {
  project_id = var.project_id
}
