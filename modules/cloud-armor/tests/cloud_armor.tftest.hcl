# Unit tests for modules/cloud-armor with a mock provider: `terraform test` from modules/cloud-armor.

mock_provider "google" {}

variables {
  project_id = "bnt-prod-app-b84d"
  name       = "bnt-prod-app-armor"
}

run "default_policy" {
  assert {
    condition     = length(google_compute_security_policy.this.rule) == 9 + 1 + 1
    error_message = "Default: 9 OWASP rules, the rate limit and the default allow."
  }

  assert {
    condition     = one([for r in google_compute_security_policy.this.rule : r.action if r.priority == 2147483647]) == "allow"
    error_message = "The default rule must allow."
  }

  assert {
    condition     = one([for r in google_compute_security_policy.this.rule : r.action if r.priority == 2000]) == "deny(403)"
    error_message = "The first OWASP rule (SQL injection) must deny with 403."
  }

  assert {
    condition     = one([for r in google_compute_security_policy.this.rule : r.action if r.priority == 3000]) == "throttle"
    error_message = "Priority 3000 must be the per-IP rate limit."
  }
}

run "blocked_ranges_and_no_rate_limit" {
  variables {
    blocked_ip_ranges     = ["203.0.113.0/24"]
    rate_limit_per_minute = null
  }

  assert {
    condition     = length([for r in google_compute_security_policy.this.rule : r if r.priority == 1000]) == 1
    error_message = "blocked_ip_ranges must add the priority 1000 deny rule."
  }

  assert {
    condition     = length([for r in google_compute_security_policy.this.rule : r if r.priority == 3000]) == 0
    error_message = "rate_limit_per_minute = null must drop the rate limit rule."
  }
}

run "bad_sensitivity_is_rejected" {
  command = plan

  variables {
    waf_sensitivity = 7
  }

  expect_failures = [var.waf_sensitivity]
}
