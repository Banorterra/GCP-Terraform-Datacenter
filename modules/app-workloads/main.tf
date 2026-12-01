# Module app-workloads: everything that runs code for one application (MIG, GKE, Cloud SQL, GCS).
# Lives in its application service project (stage 4); joins the Shared VPC of its environment (stage 3).
# CMEK keys come from stage 2.
#
# Toggle-driven: all envs call the same module; dev disables GKE and Cloud SQL, qa enables both without HA,
# prod enables both with HA + DR replica.

locals {
  name          = "${var.prefix}-${var.env}-${var.app}"
  zone          = "${var.region}-a" # single-zone resources land here
  dr_region_eff = var.dr_region
  sql_key_dr    = coalesce(lookup(var.cmek_keys_dr, "sql", null), var.cmek_keys.sql)

  # Resource names (projects/<host>/...) from the self links: Filestore and Cloud Run in a Shared VPC want these.
  network_path = regex("projects/.+$", var.network_self_link)
  subnet_path  = regex("projects/.+$", var.subnet_self_link)
}

# Read the project to know its number (for service agent emails that need the number, not the ID).
data "google_project" "this" {
  project_id = var.project_id
}

check "gke_needs_secondary_ranges" {
  assert {
    condition     = !var.enable_gke || (contains(var.secondary_range_names, "pods") && contains(var.secondary_range_names, "services"))
    error_message = "enable_gke = true needs 'pods' and 'services' in var.secondary_range_names. Set them in stage 3 spoke's var.secondary_ranges for this env."
  }
}
