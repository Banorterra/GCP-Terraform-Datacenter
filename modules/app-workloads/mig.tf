# Regional Managed Instance Group with Shielded VM, autoscaling and autohealing. Internal IPs only
# (org policy forbids external IPs). Health checks on tcp:80 with the python responder running via
# startup script, which also doubles as the Sprint 4 gate VM for connectivity tests from on-prem.

resource "google_compute_instance_template" "mig" {
  project      = var.project_id
  name_prefix  = "${local.name}-mig-"
  machine_type = var.mig_machine_type
  region       = var.region
  # Network tags must match the spoke firewall (modules/network-spoke): "ssh" opens 22 from IAP and
  # "allow-onprem" opens ICMP and 80/443 from on-prem, so the Sprint 4 gate (ping/curl from on-prem) works.
  tags = ["app", "ssh", "allow-onprem"]

  disk {
    source_image = var.mig_image
    auto_delete  = true
    boot         = true
    disk_size_gb = 10
    disk_type    = "pd-balanced"
  }

  network_interface {
    subnetwork         = var.subnet_self_link
    subnetwork_project = var.host_project_id
    # No access_config: no external IP (org policy).
  }

  shielded_instance_config {
    enable_secure_boot          = true
    enable_vtpm                 = true
    enable_integrity_monitoring = true
  }

  service_account {
    email  = google_service_account.mig.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  metadata_startup_script = <<-EOT
    #!/bin/bash
    set -eu
    apt-get update -y
    apt-get install -y python3 dnsutils iputils-ping nfs-common # nfs-common: mount Filestore
    cat >/etc/systemd/system/${var.app}.service <<SVC
    [Unit]
    Description=${var.app} responder
    After=network-online.target
    [Service]
    ExecStart=/usr/bin/python3 -m http.server 80
    Restart=always
    [Install]
    WantedBy=multi-user.target
    SVC
    systemctl daemon-reload
    systemctl enable --now ${var.app}.service
  EOT

  labels = merge(var.labels, { app = var.app })

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_service_account" "mig" {
  project      = var.project_id
  account_id   = "${substr(var.app, 0, 10)}-mig-sa"
  display_name = "MIG service account for ${var.app} in ${var.env}. Managed by Terraform."
}

resource "google_compute_health_check" "mig" {
  project = var.project_id
  name    = "${local.name}-mig-hc"

  check_interval_sec  = 15
  timeout_sec         = 5
  healthy_threshold   = 2
  unhealthy_threshold = 3

  tcp_health_check {
    port = 80
  }
}

resource "google_compute_region_instance_group_manager" "mig" {
  project            = var.project_id
  name               = "${local.name}-mig"
  base_instance_name = local.name
  region             = var.region

  version {
    instance_template = google_compute_instance_template.mig.id
  }

  named_port {
    name = "http"
    port = 80
  }

  auto_healing_policies {
    health_check      = google_compute_health_check.mig.id
    initial_delay_sec = 90
  }

  update_policy {
    type                         = "PROACTIVE"
    minimal_action               = "REPLACE"
    max_surge_fixed              = 3
    max_unavailable_fixed        = 0
    instance_redistribution_type = "PROACTIVE"
  }
}

resource "google_compute_region_autoscaler" "mig" {
  project = var.project_id
  name    = "${local.name}-mig-as"
  region  = var.region
  target  = google_compute_region_instance_group_manager.mig.id

  autoscaling_policy {
    max_replicas    = var.mig_max_replicas
    min_replicas    = var.mig_min_replicas
    cooldown_period = 60

    cpu_utilization {
      target = 0.6
    }
  }
}

# No subnet IAM here: stage 4's app-project module already grants roles/compute.networkUser on this
# subnet to the Google APIs agent (<project_number>@cloudservices.gserviceaccount.com), which is what
# creates VMs in a Shared VPC. The per-VM SA above does not need that role (it is the VM's runtime
# identity, not the one that places it in the subnet). Granting it from here would also fail: the
# stage 5 pipeline SA has compute.networkUser on the host project but not compute.securityAdmin, so
# setIamPolicy on a host-project subnet is denied.
