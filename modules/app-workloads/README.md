# modules/app-workloads

All the runtime resources of one application for one environment:
- **MIG** (always on): regional Managed Instance Group with Shielded VM, autoscaling, autohealing, dedicated SA, IAP-SSH tag.
- **Cloud Storage** (always on): buckets with CMEK, versioning, lifecycle rules.
- **GKE** (optional): private cluster + custom node pool, Workload Identity, Binary Authorization, Dataplane V2, CMEK on nodes. Regional in prod, zonal in qa.
- **External HTTP(S) load balancer + Cloud Armor** (optional, `enable_lb`): global external Application Load Balancer in front of the MIG (`modules/load-balancer`) with a Cloud Armor policy (`modules/cloud-armor`: rate limit per IP; OWASP WAF rules only with `armor_owasp_rules`, off by default because the team's projects have a quota of 0 advanced rules). HTTP on the load balancer IP; HTTPS with a managed certificate when `lb_domains` is set.
- **Memorystore for Redis** (optional, `enable_redis`): private IP from the stage 3 PSA range, AUTH and TLS in transit, CMEK at rest with the stage 2 `sql` key (the databases key). BASIC in qa, STANDARD_HA (standby replica + automatic failover) in prod.
- **Filestore** (optional, `enable_filestore`): NFS share (BASIC_HDD, 1 TiB) with a private IP from the PSA range. The MIG VMs have `nfs-common` to mount it.
- **Cloud Run** (optional, `enable_cloud_run`): serverless service (Google's `hello` image by default) with Direct VPC egress to the subnet, authentication required (`cloud_run_invokers`), scales to zero.
- **Cloud SQL Postgres** (optional): private IP (Private Service Access), CMEK, HA in prod, optional cross-region read replica. Admin password read from Secret Manager with an ephemeral + write-only attr so it never lands in state.

Lives in its application service project (stage 4 output `app_project_ids[<app>]`).
Attaches to the environment's Shared VPC (stage 3 spoke outputs `host_project_id`, `subnet_self_link`).
Uses CMEK keys from stage 2 (`kms_key_ids.{primary,dr}.{storage,sql,gke}`).

## Toggles

| Variable | Default | Enables |
|---|---|---|
| `enable_gke` | `false` | Private GKE cluster + node pool |
| `gke_regional` | `false` | Regional (prod) vs zonal (qa) GKE |
| `enable_cloud_sql` | `false` | Private Cloud SQL + PSA peering |
| `sql_ha` | `false` | REGIONAL (HA) vs ZONAL Cloud SQL |
| `sql_create_dr_replica` | `false` | Cross-region read replica in `dr_region` |
| `enable_redis` | `false` | Memorystore for Redis (`redis_ha` = STANDARD_HA) |
| `enable_lb` | `false` | External load balancer + Cloud Armor in front of the MIG (`lb_domains` adds HTTPS) |
| `enable_armor` | `true` | Cloud Armor policy on the load balancer; off where the project has a Cloud Armor quota of 0 (SECURITY_POLICY_RULES) |
| `enable_filestore` | `false` | Filestore BASIC_HDD (`filestore_capacity_gb`, 1024 minimum) |
| `enable_cloud_run` | `false` | Cloud Run service with Direct VPC egress (`cloud_run_image`, `cloud_run_invokers`) |

Typical envs:
- **dev**: toggles all off → MIG + GCS only. Cheap.
- **qa**: `enable_gke = true` (zonal), `enable_cloud_sql = true` (no HA) → MIG + GKE + Cloud SQL + GCS.
- **prod**: `enable_gke = true` + `gke_regional = true`, `enable_cloud_sql = true` + `sql_ha = true` + `sql_create_dr_replica = true`.

## Not here (follow-ups)

- Internal Load Balancer for GKE services.
- Backup and DR Service: future improvement, see ADR 0010.
- CMEK for Filestore: the BASIC tiers do not support it.
