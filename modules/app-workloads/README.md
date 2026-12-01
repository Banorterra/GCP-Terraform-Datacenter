# modules/app-workloads

All the runtime resources of one application for one environment:
- **MIG** (always on): regional Managed Instance Group with Shielded VM, autoscaling, autohealing, dedicated SA, IAP-SSH tag.
- **Cloud Storage** (always on): buckets with CMEK, versioning, lifecycle rules.
- **GKE** (optional): private cluster + custom node pool, Workload Identity, Binary Authorization, Dataplane V2, CMEK on nodes. Regional in prod, zonal in qa.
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

Typical envs:
- **dev**: toggles all off → MIG + GCS only. Cheap.
- **qa**: `enable_gke = true` (zonal), `enable_cloud_sql = true` (no HA) → MIG + GKE + Cloud SQL + GCS.
- **prod**: `enable_gke = true` + `gke_regional = true`, `enable_cloud_sql = true` + `sql_ha = true` + `sql_create_dr_replica = true`.

## Not here (follow-ups)

- External HTTPS Load Balancer with Cloud Armor (`modules/https-lb`).
- Internal Load Balancer for GKE services.
- Filestore, Memorystore.
- Backup and DR Service (needs beta resources; separate PR).
