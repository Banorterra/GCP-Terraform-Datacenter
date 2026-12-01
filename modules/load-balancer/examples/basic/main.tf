# Minimal use of modules/load-balancer: HTTP load balancer in front of an existing regional MIG, with a Cloud Armor
# policy. Run from this folder with `terraform init && terraform plan` and the variables below.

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
  description = "Project of the MIG and the load balancer."
  type        = string
}

variable "instance_group" {
  description = "instance_group URL of the MIG (it must have the named port http)."
  type        = string
}

variable "health_check_id" {
  description = "Global health check of the MIG."
  type        = string
}

module "armor" {
  source = "../../../cloud-armor"

  project_id = var.project_id
  name       = "example-armor"
}

module "lb" {
  source = "../.."

  project_id      = var.project_id
  name            = "example"
  backend_groups  = [var.instance_group]
  health_check_id = var.health_check_id
  security_policy = module.armor.policy_id
}

output "url" {
  value = module.lb.url
}
