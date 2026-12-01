# External HTTP(S) load balancer with Cloud Armor in front of the MIG (optional, var.enable_lb). The MIG keeps
# internal IPs only: the public entry point is the load balancer's global IP, and every request goes through the
# Cloud Armor policy (rate limit per IP, and the OWASP WAF rules when the quota allows them) before it reaches a VM.

module "armor" {
  source = "../cloud-armor"
  count  = var.enable_lb && var.enable_armor ? 1 : 0

  project_id            = var.project_id
  name                  = "${local.name}-armor"
  rate_limit_per_minute = var.armor_rate_limit_per_minute
  owasp_rules           = var.armor_owasp_rules
}

module "lb" {
  source = "../load-balancer"
  count  = var.enable_lb ? 1 : 0

  project_id      = var.project_id
  name            = local.name
  backend_groups  = [google_compute_region_instance_group_manager.mig.instance_group]
  port_name       = "http" # named_port of the MIG
  health_check_id = google_compute_health_check.mig.id
  security_policy = try(module.armor[0].policy_id, null)
  domains         = var.lb_domains
  labels          = merge(var.labels, { app = var.app })
}
