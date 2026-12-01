variable "project_id" {
  description = "Project that owns the policy (the application project of stage 4)."
  type        = string
}

variable "name" {
  description = "Policy name, e.g. bnt-prod-app-armor."
  type        = string
}

variable "owasp_rules" {
  description = <<-EOT
    Preconfigured WAF rules (OWASP ModSecurity Core Rule Set) that deny with 403, by rule name. Sensitivity 1
    is the least false positives. See https://cloud.google.com/armor/docs/waf-rules.
  EOT
  type        = list(string)
  default = [
    "sqli-v33-stable",
    "xss-v33-stable",
    "lfi-v33-stable",
    "rfi-v33-stable",
    "rce-v33-stable",
    "methodenforcement-v33-stable",
    "scannerdetection-v33-stable",
    "protocolattack-v33-stable",
    "sessionfixation-v33-stable",
  ]
}

variable "waf_sensitivity" {
  description = "Sensitivity level of the preconfigured WAF rules (1 to 4; higher catches more and blocks more by mistake)."
  type        = number
  default     = 1

  validation {
    condition     = var.waf_sensitivity >= 1 && var.waf_sensitivity <= 4
    error_message = "waf_sensitivity must be between 1 and 4."
  }
}

variable "rate_limit_per_minute" {
  description = "Requests per minute allowed from one client IP before Cloud Armor answers 429. null turns the rule off."
  type        = number
  default     = 300
}

variable "blocked_ip_ranges" {
  description = "Client IP ranges always denied (for example, an address seen attacking). Up to 10 per rule."
  type        = list(string)
  default     = []
}
