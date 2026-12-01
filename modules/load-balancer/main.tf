# Global external Application Load Balancer (HTTP/HTTPS, scheme EXTERNAL_MANAGED) in front of instance groups.
#
# Request path:
#   client -> global IP (google_compute_global_address)
#          -> forwarding rule :80 (and :443 when domains are set)
#          -> target HTTP(S) proxy (terminates TLS with the managed certificate)
#          -> URL map (all paths to the one backend service)
#          -> backend service (Cloud Armor policy, health check, logging)
#          -> instance group (the MIG) on the named port
#
# The VMs keep internal IPs only. The proxies reach them from 35.191.0.0/16 and 130.211.0.0/22, which the stage 3
# spoke firewall already allows (allow_health_checks).

locals {
  https = length(var.domains) > 0
}

resource "google_compute_global_address" "this" {
  project = var.project_id
  name    = "${var.name}-lb-ip"
  labels  = var.labels
}

resource "google_compute_backend_service" "this" {
  project               = var.project_id
  name                  = "${var.name}-lb-backend"
  protocol              = "HTTP"
  port_name             = var.port_name
  load_balancing_scheme = "EXTERNAL_MANAGED"
  timeout_sec           = 30
  health_checks         = [var.health_check_id]
  security_policy       = var.security_policy

  dynamic "backend" {
    for_each = toset(var.backend_groups)
    content {
      group           = backend.value
      balancing_mode  = "UTILIZATION"
      capacity_scaler = 1.0
    }
  }

  log_config {
    enable      = var.enable_logging
    sample_rate = var.enable_logging ? 1.0 : null
  }
}

resource "google_compute_url_map" "this" {
  project         = var.project_id
  name            = "${var.name}-lb"
  default_service = google_compute_backend_service.this.id
}

# --- HTTP (always) ---------------------------------------------------------------------------------------
# Without domains, port 80 serves the application. With domains, port 80 only redirects to HTTPS.

resource "google_compute_url_map" "redirect" {
  count   = local.https ? 1 : 0
  project = var.project_id
  name    = "${var.name}-lb-redirect"

  default_url_redirect {
    https_redirect         = true
    redirect_response_code = "MOVED_PERMANENTLY_DEFAULT"
    strip_query            = false
  }
}

resource "google_compute_target_http_proxy" "this" {
  project = var.project_id
  name    = "${var.name}-lb-http"
  url_map = local.https ? google_compute_url_map.redirect[0].id : google_compute_url_map.this.id
}

resource "google_compute_global_forwarding_rule" "http" {
  project               = var.project_id
  name                  = "${var.name}-lb-http"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_address            = google_compute_global_address.this.id
  port_range            = "80"
  target                = google_compute_target_http_proxy.this.id
  labels                = var.labels
}

# --- HTTPS (when domains are set) -----------------------------------------------------------------------

resource "google_compute_managed_ssl_certificate" "this" {
  count   = local.https ? 1 : 0
  project = var.project_id
  name    = "${var.name}-lb-cert"

  managed {
    domains = var.domains
  }
}

resource "google_compute_target_https_proxy" "this" {
  count            = local.https ? 1 : 0
  project          = var.project_id
  name             = "${var.name}-lb-https"
  url_map          = google_compute_url_map.this.id
  ssl_certificates = [google_compute_managed_ssl_certificate.this[0].id]
}

resource "google_compute_global_forwarding_rule" "https" {
  count                 = local.https ? 1 : 0
  project               = var.project_id
  name                  = "${var.name}-lb-https"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_address            = google_compute_global_address.this.id
  port_range            = "443"
  target                = google_compute_target_https_proxy.this[0].id
  labels                = var.labels
}
