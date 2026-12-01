# Stage 5 envs/prod plan test. Mocks google/google-beta and stubs the three remote states.

mock_provider "google" {}
mock_provider "google-beta" {}

override_data {
  target = data.terraform_remote_state.security
  values = {
    outputs = {
      kms_key_ids = {
        primary = { storage = "proj/kr/storage", sql = "proj/kr/sql", gke = "proj/kr/gke" }
        dr      = { storage = "proj/kr/storage-dr", sql = "proj/kr/sql-dr", gke = "proj/kr/gke-dr" }
      }
      secret_ids = { "sql-admin-pass" = "projects/bnt-c-security/secrets/sql-admin-pass" }
    }
  }
}

override_data {
  target = data.terraform_remote_state.network
  values = {
    outputs = {
      host_project_id       = "bnt-prod-net-host"
      network_self_link     = "https://www.googleapis.com/compute/v1/projects/bnt-prod-net-host/global/networks/bnt-prod-spoke-vpc"
      subnet_self_link      = "https://www.googleapis.com/compute/v1/projects/bnt-prod-net-host/regions/northamerica-south1/subnetworks/bnt-prod-spoke-subnet"
      secondary_range_names = ["pods", "services"]
      psa_range_name        = "bnt-prod-psa"
    }
  }
}

override_data {
  target = data.terraform_remote_state.projects
  values = {
    outputs = {
      app_project_ids    = { app = "bnt-prod-app-xxxx" }
      app_service_agents = { app = {} }
    }
  }
}

variables {
  org_id          = "123456789012"
  billing_account = "ABCDEF-123456-7890AB"
  environment     = "prod"
  state_bucket    = "mock-state-bucket"
  project_prefix  = "bnt"
  labels          = { owner = "equipo6", cost_center = "ti-001" }
  apps = {
    app = {
      mig_machine_type        = "e2-small"
      mig_min_replicas        = 2
      mig_max_replicas        = 4
      enable_gke              = true
      gke_regional            = true
      enable_cloud_sql        = true
      sql_ha                  = true
      sql_create_dr_replica   = true
      sql_deletion_protection = false
      storage_buckets         = { data = {} }
    }
  }
}

run "apps_shape" {
  command = plan

  assert {
    condition     = length(keys(module.app)) == 1 && contains(keys(module.app), "app")
    error_message = "prod must plan exactly one app named 'app'."
  }

  assert {
    condition     = var.apps["app"].enable_gke == true && var.apps["app"].gke_regional == true
    error_message = "prod must have GKE enabled and regional."
  }

  assert {
    condition     = var.apps["app"].enable_cloud_sql == true && var.apps["app"].sql_ha == true
    error_message = "prod must have Cloud SQL enabled with HA."
  }

  assert {
    condition     = var.apps["app"].sql_create_dr_replica == true
    error_message = "prod must create the cross-region Cloud SQL replica."
  }

  assert {
    condition     = length(var.apps["app"].storage_buckets) >= 1
    error_message = "Every app must declare at least one storage bucket."
  }

  assert {
    condition     = var.apps["app"].sql_deletion_protection == false
    error_message = "prod Cloud SQL must stay destroyable (deletion_protection = false) so destroy.yml can remove it."
  }
}

run "cmek_keys_resolved" {
  command = plan

  assert {
    condition     = local.cmek_primary.storage == "proj/kr/storage" && local.cmek_primary.sql == "proj/kr/sql" && local.cmek_primary.gke == "proj/kr/gke"
    error_message = "Primary CMEK keys must resolve from stage 2 remote state."
  }

  assert {
    condition     = local.cmek_dr.sql == "proj/kr/sql-dr"
    error_message = "DR CMEK key for Cloud SQL must resolve for the DR replica."
  }

  assert {
    condition     = local.network.psa_range_name == "bnt-prod-psa"
    error_message = "psa_range_name must come from stage 3 spoke."
  }
}
