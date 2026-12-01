# ADR 0010: Backup and DR Service left as a future improvement

- Status: Proposed
- Date: 2026-12-01
- Deciders: Equipo 6 (Jesús Cedillo, Hervey Navarro, Adrián Güereque)

## Context
The spec asks for Backup and DR Service with 30-day retention for the workloads. Stage 4 already turns on
`backupdr.googleapis.com` in each application project and gives the stage 5 account `roles/backupdr.admin`, but
stage 5 does not create a backup vault or backup plans yet.

To do it right, Backup and DR needs:
- A backup vault (`google_backup_dr_backup_vault`) with a minimum enforced retention, which locks the backups:
  while that retention runs, the vault cannot be deleted. That breaks the sandbox cycle of the team (apply, test,
  destroy) the same way the locked log bucket broke it in stage 1.
- A backup plan per resource type and its association with each VM or disk, plus the permissions of the vault's
  service agent on the resources and on the CMEK keys.
- Several of those resources were still beta in the provider the repo uses (`google ~> 6.0`).

## Options
| Option | Pros | Cons |
|---|---|---|
| Backup and DR Service now | Covers the spec item literally | A locked vault cannot be destroyed for 30 days; more agents and grants; beta resources; little time before delivery (2026-12-03) |
| Future improvement, with the backups the platform already has | Stage 5 stays destroyable; nothing new to lock | The spec item stays open |

## Decision
Leave Backup and DR Service as a future improvement. Until then the data is protected by:
- Cloud SQL: automatic daily backups and point-in-time recovery, and in prod a cross-region replica in
  us-south1 (Dallas).
- Cloud Storage: versioning and lifecycle rules on the buckets, and in prod a separate `backups` bucket.
- Memorystore: STANDARD_HA in prod (standby replica in another zone).
- Infrastructure: everything is code, so a destroyed environment comes back with the apply pipeline.

## Why
The team's rule is to apply, test and destroy the expensive stages right away. A vault with enforced retention
cannot be deleted for 30 days, so it would leave resources (and cost) behind after every test, and there is not
enough time before the delivery to build and test the plans, associations and grants.

## Consequences
- The 30-day retention of the spec is not enforced by a vault. Cloud SQL keeps 7 backups by default.
- To add it later: a `backup-dr` module with the vault (in the security/backup project of ADR 0008 or in each
  application project), one backup plan for Compute Engine (MIG disks) with 30-day retention, the associations,
  and the vault agent's grants on the stage 2 keys. Apply it outside the destroy cycle, or with a short
  retention in the sandbox.
