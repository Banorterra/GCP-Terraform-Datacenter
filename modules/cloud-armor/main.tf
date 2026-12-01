# Cloud Armor security policy (the WAF in front of the external load balancer). Rules are evaluated from the
# lowest priority number up; the first match decides. The last rule (2147483647) is the default: allow.
#
#   1000        deny the blocked IP ranges (if any)
#   2000..      one rule per OWASP preconfigured expression (SQL injection, XSS, LFI, RFI, RCE, ...): deny 403
#   3000        rate limit per client IP: 429 above rate_limit_per_minute
#   2147483647  allow everything else

locals {
  waf_rules = { for i, rule in var.owasp_rules : rule => 2000 + i }
}

resource "google_compute_security_policy" "this" {
  project     = var.project_id
  name        = var.name
  description = "WAF (OWASP CRS) and rate limiting for the external load balancer. Managed by Terraform."
  type        = "CLOUD_ARMOR"

  dynamic "rule" {
    for_each = length(var.blocked_ip_ranges) > 0 ? [1] : []
    content {
      action      = "deny(403)"
      priority    = 1000
      description = "Blocked client IP ranges."
      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = var.blocked_ip_ranges
        }
      }
    }
  }

  dynamic "rule" {
    for_each = local.waf_rules
    content {
      action      = "deny(403)"
      priority    = rule.value
      description = "OWASP CRS: ${rule.key}"
      match {
        expr {
          expression = "evaluatePreconfiguredWaf('${rule.key}', {'sensitivity': ${var.waf_sensitivity}})"
        }
      }
    }
  }

  dynamic "rule" {
    for_each = var.rate_limit_per_minute == null ? [] : [1]
    content {
      action      = "throttle"
      priority    = 3000
      description = "Rate limit per client IP."
      match {
        versioned_expr = "SRC_IPS_V1"
        config {
          src_ip_ranges = ["*"]
        }
      }
      rate_limit_options {
        conform_action = "allow"
        exceed_action  = "deny(429)"
        enforce_on_key = "IP"
        rate_limit_threshold {
          count        = var.rate_limit_per_minute
          interval_sec = 60
        }
      }
    }
  }

  rule {
    action      = "allow"
    priority    = 2147483647
    description = "Default: allow."
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
  }
}
