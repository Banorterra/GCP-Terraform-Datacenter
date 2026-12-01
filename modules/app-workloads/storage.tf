# Cloud Storage buckets with CMEK, versioning and lifecycle rules. Public access is already
# blocked at the org level by storage.publicAccessPrevention (stage 1 org policy).
#
# Bucket names are globally unique; appending the project number's last 4 digits gives a stable,
# low-collision suffix.

locals {
  project_suffix = substr(data.google_project.this.number, length(data.google_project.this.number) - 4, 4)
}

resource "google_storage_bucket" "app" {
  for_each = var.storage_buckets

  project                     = var.project_id
  name                        = "${local.name}-${each.key}-${local.project_suffix}"
  location                    = var.region
  storage_class               = "STANDARD"
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  force_destroy               = true

  versioning {
    enabled = coalesce(each.value.versioning, true)
  }

  encryption {
    default_kms_key_name = var.cmek_keys.storage
  }

  lifecycle_rule {
    condition {
      age        = coalesce(each.value.lifecycle_age_days, 30)
      with_state = "ARCHIVED"
    }
    action {
      type = "Delete"
    }
  }

  labels = merge(var.labels, { app = var.app })
}
