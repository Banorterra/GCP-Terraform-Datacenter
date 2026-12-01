# Minimal use of modules/cloud-armor: the WAF policy with the default OWASP rules and rate limit, plus one blocked
# range. Run from this folder with `terraform init && terraform plan -var project_id=<project>`.

terraform {
  required_version = ">= 1.9"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

variable "project_id" {
  description = "Project that owns the policy."
  type        = string
}

module "armor" {
  source = "../.."

  project_id        = var.project_id
  name              = "example-armor"
  blocked_ip_ranges = ["203.0.113.0/24"]
}

output "policy_id" {
  value = module.armor.policy_id
}
