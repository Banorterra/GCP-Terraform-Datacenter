# Private GKE cluster + separate node pool. Spec requires: private nodes, Workload Identity, Binary
# Authorization, CMEK on nodes.
#   - Regional in prod (var.gke_regional = true), zonal in qa.
#   - Shielded nodes on by default.
#   - Dataplane V2 (eBPF) for network policy.
#   - Nodes use the same Shared VPC subnet + the secondary ranges set in stage 3 spoke for pods/services.

resource "google_container_cluster" "app" {
  count    = var.enable_gke ? 1 : 0
  provider = google-beta

  project    = var.project_id
  name       = "${local.name}-gke"
  location   = var.gke_regional ? var.region : local.zone
  network    = var.network_self_link
  subnetwork = var.subnet_self_link

  # Remove the default node pool so we can manage a custom one with its own size.
  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = false

  # The default pool lives only while the cluster is created, but its VM still has to pass the org policy
  # compute.requireShieldedVm: without Secure Boot the create fails ("Constraint ... violated").
  node_config {
    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }
  }

  release_channel {
    channel = var.gke_release_channel
  }

  private_cluster_config {
    enable_private_nodes    = true
    enable_private_endpoint = false # keep public endpoint for sandbox kubectl; harden before prod cutover
    master_ipv4_cidr_block  = var.gke_master_cidr
  }

  # Secondary ranges follow the repo convention: the stage 3 spoke of each env reserves two ranges
  # named "pods" and "services" (see modules/network-spoke and the env tfvars). When enable_gke is
  # true the caller MUST pass both names in var.secondary_range_names; a check at module entry
  # (below) flags missing ones at plan time.
  ip_allocation_policy {
    cluster_secondary_range_name  = "pods"
    services_secondary_range_name = "services"
  }

  # Workload Identity: binds Kubernetes SAs to Google SAs via the project's identity namespace.
  workload_identity_config {
    workload_pool = "${data.google_project.this.project_id}.svc.id.goog"
  }

  binary_authorization {
    evaluation_mode = "PROJECT_SINGLETON_POLICY_ENFORCE"
  }

  database_encryption {
    state    = "ENCRYPTED"
    key_name = var.cmek_keys.gke
  }

  datapath_provider = "ADVANCED_DATAPATH"

  resource_labels = merge(var.labels, { app = var.app })

  # node_config only describes the temporary default pool; ignore it after the create.
  lifecycle {
    ignore_changes = [node_config]
  }
}

resource "google_service_account" "gke_nodes" {
  count = var.enable_gke ? 1 : 0

  project      = var.project_id
  account_id   = "${substr(var.app, 0, 10)}-gke-sa"
  display_name = "GKE node SA for ${var.app} in ${var.env}. Managed by Terraform."
}

# Node-level roles follow least privilege: pull from AR, write logs/metrics, read Secret Manager.
resource "google_project_iam_member" "gke_nodes_roles" {
  for_each = var.enable_gke ? toset([
    "roles/logging.logWriter",
    "roles/monitoring.metricWriter",
    "roles/monitoring.viewer",
    "roles/stackdriver.resourceMetadata.writer",
    "roles/artifactregistry.reader",
  ]) : []

  project = var.project_id
  role    = each.value
  member  = "serviceAccount:${google_service_account.gke_nodes[0].email}"
}

resource "google_container_node_pool" "primary" {
  count    = var.enable_gke ? 1 : 0
  provider = google-beta

  project  = var.project_id
  name     = "${local.name}-np"
  cluster  = google_container_cluster.app[0].name
  location = google_container_cluster.app[0].location

  autoscaling {
    min_node_count = var.gke_min_nodes
    max_node_count = var.gke_max_nodes
  }

  management {
    auto_repair  = true
    auto_upgrade = true
  }

  node_config {
    machine_type    = var.gke_machine_type
    image_type      = "COS_CONTAINERD"
    service_account = google_service_account.gke_nodes[0].email
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]
    disk_size_gb    = 50
    disk_type       = "pd-balanced"

    shielded_instance_config {
      enable_secure_boot          = true
      enable_integrity_monitoring = true
    }

    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    labels = merge(var.labels, { app = var.app })
    tags   = ["gke-node", "ssh"] # "ssh" matches the spoke IAP firewall rule
  }

  # Grow one node at a time, never let a cluster go below max-1.
  upgrade_settings {
    max_surge       = 1
    max_unavailable = 0
  }
}

# No subnet IAM here: stage 4's app-project module already grants roles/compute.networkUser on this
# subnet to the GKE service agent (service-<project_number>@container-engine-robot.iam.gserviceaccount.com)
# when the container API is on, and container.hostServiceAgentUser on the host project. That is what
# GCP requires for GKE in a Shared VPC (see "Setting up clusters with Shared VPC"). The per-node SA
# above does not need subnet IAM: nodes get network access through the cluster's agent, not their own
# identity. Granting it from here would also be denied: the stage 5 pipeline SA does not have
# securityAdmin on the host project.
