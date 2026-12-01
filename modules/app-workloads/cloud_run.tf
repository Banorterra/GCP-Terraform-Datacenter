# Cloud Run (optional, var.enable_cloud_run): a serverless container that scales to zero, so it costs nothing
# while nobody calls it.
#   - Image: Google's sample "hello" by default (var.cloud_run_image); the app team swaps it for its own.
#   - Direct VPC egress: the instances get IPs in the subnet of the environment, so the service reaches private
#     IPs (Cloud SQL, Memorystore, on-prem through the VPN) without a Serverless VPC Access connector.
#     PRIVATE_RANGES_ONLY: only traffic to private ranges goes through the VPC; the rest goes straight out.
#     Stage 4 makes the Cloud Run service agent Network User on the subnet.
#   - Authentication required: the org policy iam.allowedPolicyMemberDomains forbids allUsers, so only the
#     members in var.cloud_run_invokers may call it (with an identity token).
#
# To test it (Cloud Shell, as a member of an invoker group):
#   curl -H "Authorization: Bearer $(gcloud auth print-identity-token)" <url>

resource "google_service_account" "run" {
  count = var.enable_cloud_run ? 1 : 0

  project      = var.project_id
  account_id   = "${substr(var.app, 0, 10)}-run-sa"
  display_name = "Cloud Run service account for ${var.app} in ${var.env}. Managed by Terraform."
}

resource "google_cloud_run_v2_service" "app" {
  count = var.enable_cloud_run ? 1 : 0

  project             = var.project_id
  name                = "${local.name}-run"
  location            = var.region
  ingress             = "INGRESS_TRAFFIC_ALL"
  deletion_protection = false # sandbox: destroy.yml must be able to delete it

  template {
    service_account = google_service_account.run[0].email

    scaling {
      min_instance_count = 0
      max_instance_count = var.cloud_run_max_instances
    }

    vpc_access {
      network_interfaces {
        subnetwork = local.subnet_path
      }
      egress = "PRIVATE_RANGES_ONLY"
    }

    containers {
      image = var.cloud_run_image

      resources {
        limits = {
          cpu    = "1"
          memory = "512Mi"
        }
      }
    }
  }

  labels = merge(var.labels, { app = var.app })
}

resource "google_cloud_run_v2_service_iam_member" "invoker" {
  for_each = var.enable_cloud_run ? toset(var.cloud_run_invokers) : toset([])

  project  = var.project_id
  location = var.region
  name     = google_cloud_run_v2_service.app[0].name
  role     = "roles/run.invoker"
  member   = each.value
}
