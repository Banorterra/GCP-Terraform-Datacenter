# Memorystore for Redis (optional, var.enable_redis): managed cache with a private IP only.
#   - connect_mode PRIVATE_SERVICE_ACCESS: takes its IP from the PSA range that the stage 3 spoke already
#     reserved and peered (the same range as Cloud SQL), so no new peering is created here.
#   - BASIC (one node) in qa; STANDARD_HA in prod (a standby replica in another zone with automatic failover).
#   - AUTH and in-transit encryption (TLS) on. Encryption at rest is Google-managed: CMEK would need a KMS grant
#     to the Redis service agent in stage 4 (follow-up).

resource "google_redis_instance" "app" {
  count = var.enable_redis ? 1 : 0

  project        = var.project_id
  name           = "${local.name}-redis"
  display_name   = "${var.app} cache (${var.env})"
  region         = var.region
  tier           = var.redis_ha ? "STANDARD_HA" : "BASIC"
  memory_size_gb = var.redis_memory_gb
  redis_version  = "REDIS_7_2"

  authorized_network = var.network_self_link
  connect_mode       = "PRIVATE_SERVICE_ACCESS"
  reserved_ip_range  = var.psa_range_name

  auth_enabled            = true
  transit_encryption_mode = "SERVER_AUTHENTICATION"

  labels = merge(var.labels, { app = var.app })
}
