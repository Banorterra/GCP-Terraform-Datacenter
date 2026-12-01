# Architecture Decision Records

One file per decision: options considered, the choice, and why (the landing-zone guide's Step 6).
Copy `0000-template.md`, number it, and add it to the index.

| ADR | Decision | Status |
|---|---|---|
| [0001](0001-foundation-base.md) | Build on the example foundation + CFT modules | Proposed |
| [0002](0002-network-topology.md) | Hub-and-spoke on Shared VPC, no spoke-to-spoke | Accepted (spec) |
| [0003](0003-ci-cd-tool.md) | GitHub Actions with Workload Identity Federation | Proposed (client chooses) |
| [0004](0004-terraform-version.md) | Terraform version and licence | Proposed |
| [0005](0005-regions.md) | northamerica-south1 (Queretaro) primary, us-south1 (Dallas) DR | Accepted |
| [0006](0006-security-stage.md) | Software KMS keys, write-only generated secrets, VPC-SC in dry-run | Proposed |
| [0007](0007-multiple-billing-accounts.md) | Spread projects over the team's free-trial billing accounts | Proposed |
| [0008](0008-security-logs-backup-project.md) | Security, audit logs and backups in one common project | Proposed |
| [0009](0009-app-project-module.md) | Own module for application projects, with a random ID suffix | Proposed |
| [0010](0010-backup-dr-future.md) | Backup and DR Service left as a future improvement | Proposed |

Statuses: Proposed (needs a sign-off) / Accepted / Superseded by NNNN.
