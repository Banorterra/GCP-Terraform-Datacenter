variable "project_id" {
  description = "Project that owns the load balancer (the application project of stage 4, same as the backends)."
  type        = string
}

variable "name" {
  description = "Name prefix of every load balancer resource, e.g. bnt-prod-app."
  type        = string
}

variable "backend_groups" {
  description = "Instance groups behind the load balancer (the MIG's instance_group URL). They must have the named port port_name."
  type        = list(string)
}

variable "port_name" {
  description = "Named port of the instance groups that receives the traffic."
  type        = string
  default     = "http"
}

variable "health_check_id" {
  description = "Global health check of the backends (the MIG's own health check can be reused)."
  type        = string
}

variable "security_policy" {
  description = "Cloud Armor policy ID attached to the backend service (modules/cloud-armor). null = no WAF."
  type        = string
  default     = null
}

variable "domains" {
  description = <<-EOT
    Domains for a Google-managed TLS certificate. When not empty the load balancer also listens on 443 and port 80
    redirects to HTTPS. The certificate becomes ACTIVE only after the domains' DNS A records point to the
    load balancer IP (output ip_address). Empty = HTTP only on port 80.
  EOT
  type        = list(string)
  default     = []
}

variable "labels" {
  description = "Labels for the IP address and the forwarding rules."
  type        = map(string)
  default     = {}
}

variable "enable_logging" {
  description = "Log every request of the backend service to Cloud Logging (sample_rate 1)."
  type        = bool
  default     = true
}
