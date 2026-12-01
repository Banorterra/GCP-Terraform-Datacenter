# Cloud SQL Postgres. Private IP only (org policy sql.restrictPublicIp), CMEK, HA in prod, optional
# cross-region replica for DR. The admin password comes from Secret Manager (stage 2 secret
# sql-admin-pass) so it never lands in code or state as plaintext.
#
# PSA peering (private services access) is NOT created here: stage 3 spoke of each env already
# reserves a range and peers it to servicenetworking (output psa_range_name). This root reuses that
# range via allocated_ip_range on the Cloud SQL instance.

# Reads the admin password from Secret Manager (stage 2 secret sql-admin-pass). Sandbox tradeoff:
# the regular data source returns the value and Terraform writes it into the state (encrypted at rest,
# bucket is private). Not acceptable for prod: swap to an ephemeral + write-only attr once the google
# provider exposes secret_manager_secret_version as an ephemeral resource (planned per upstream).
#
# _version_access only calls versions.access, which secretAccessor grants. The plain
# google_secret_manager_secret_version data source also reads the version's metadata
# (secretmanager.versions.get), which sa-terraform-workloads does not have. Same fix as the VPN key in
# stage 3 shared.
data "google_secret_manager_secret_version_access" "sql_pass" {
  count  = var.enable_cloud_sql && var.sql_admin_password_secret != null ? 1 : 0
  secret = var.sql_admin_password_secret
}

resource "google_sql_database_instance" "pg" {
  count = var.enable_cloud_sql ? 1 : 0

  project             = var.project_id
  name                = "${local.name}-pg"
  database_version    = var.sql_database_version
  region              = var.region
  deletion_protection = var.sql_deletion_protection

  encryption_key_name = var.cmek_keys.sql

  settings {
    tier              = var.sql_tier
    availability_type = var.sql_ha ? "REGIONAL" : "ZONAL"
    disk_size         = var.sql_disk_size_gb
    disk_type         = "PD_SSD"
    disk_autoresize   = true

    backup_configuration {
      enabled                        = true
      start_time                     = "03:00"
      point_in_time_recovery_enabled = true
      backup_retention_settings {
        retained_backups = 7
      }
    }

    ip_configuration {
      ipv4_enabled       = false
      private_network    = var.network_self_link
      allocated_ip_range = var.psa_range_name
    }

    maintenance_window {
      day          = 7 # Sunday
      hour         = 5
      update_track = "stable"
    }

    user_labels = merge(var.labels, { app = var.app })

    insights_config {
      query_insights_enabled  = true
      query_string_length     = 1024
      record_application_tags = true
      record_client_address   = true
    }
  }

}

resource "google_sql_user" "admin" {
  count = var.enable_cloud_sql && var.sql_admin_password_secret != null ? 1 : 0

  project         = var.project_id
  instance        = google_sql_database_instance.pg[0].name
  name            = "appadmin"
  password        = data.google_secret_manager_secret_version_access.sql_pass[0].secret_data
  deletion_policy = "ABANDON"
}

# Cross-region read replica (prod only). Replica uses the DR-region CMEK key.
resource "google_sql_database_instance" "pg_replica" {
  count = var.enable_cloud_sql && var.sql_create_dr_replica ? 1 : 0

  project              = var.project_id
  name                 = "${local.name}-pg-replica-${local.dr_region_eff}"
  database_version     = var.sql_database_version
  region               = local.dr_region_eff
  master_instance_name = google_sql_database_instance.pg[0].name
  deletion_protection  = var.sql_deletion_protection

  encryption_key_name = local.sql_key_dr

  replica_configuration {
    failover_target = false
  }

  settings {
    tier              = var.sql_tier
    availability_type = "ZONAL"
    disk_type         = "PD_SSD"
    disk_autoresize   = true

    ip_configuration {
      ipv4_enabled       = false
      private_network    = var.network_self_link
      allocated_ip_range = var.psa_range_name
    }

    user_labels = merge(var.labels, { app = var.app })
  }
}
