# Unit tests for modules/load-balancer with a mock provider: `terraform test` from modules/load-balancer.

mock_provider "google" {
  mock_resource "google_compute_global_address" {
    defaults = {
      address = "203.0.113.10"
    }
  }
}

variables {
  project_id      = "bnt-dev-app-5af2"
  name            = "bnt-dev-app"
  backend_groups  = ["https://www.googleapis.com/compute/v1/projects/bnt-dev-app-5af2/regions/northamerica-south1/instanceGroups/bnt-dev-app-mig"]
  health_check_id = "projects/bnt-dev-app-5af2/global/healthChecks/bnt-dev-app-mig-hc"
  security_policy = "projects/bnt-dev-app-5af2/global/securityPolicies/bnt-dev-app-armor"
}

run "http_only_without_domains" {
  assert {
    condition     = google_compute_backend_service.this.load_balancing_scheme == "EXTERNAL_MANAGED"
    error_message = "The backend service must be global external managed."
  }

  assert {
    condition     = google_compute_backend_service.this.security_policy == "projects/bnt-dev-app-5af2/global/securityPolicies/bnt-dev-app-armor"
    error_message = "The Cloud Armor policy must be attached to the backend service."
  }

  assert {
    condition     = length(google_compute_global_forwarding_rule.https) == 0 && length(google_compute_managed_ssl_certificate.this) == 0
    error_message = "Without domains there is no HTTPS listener nor certificate."
  }

  assert {
    condition     = google_compute_global_forwarding_rule.http.port_range == "80"
    error_message = "HTTP must listen on 80."
  }

  assert {
    condition     = output.url == "http://203.0.113.10"
    error_message = "Without domains the URL is http://<ip>."
  }
}

run "https_with_domains" {
  variables {
    domains = ["app.banorterra.com"]
  }

  assert {
    condition     = length(google_compute_global_forwarding_rule.https) == 1 && google_compute_global_forwarding_rule.https[0].port_range == "443"
    error_message = "With domains there must be an HTTPS listener on 443."
  }

  assert {
    condition     = length(google_compute_url_map.redirect) == 1
    error_message = "With domains port 80 must redirect to HTTPS."
  }

  assert {
    condition     = output.url == "https://app.banorterra.com"
    error_message = "With domains the URL is https://<first domain>."
  }
}
