# Modules

Reusable, stateless modules. Each one needs `README.md` (terraform-docs), `variables.tf` with descriptions and
validations, `outputs.tf`, an `examples/` folder and at least one `terraform test` (spec).

Where an official module exists, wrap it (pin the version) instead of rewriting it. Candidates below come from my
memory of the Cloud Foundation Toolkit registry: confirm each name and pick the version on the Terraform Registry
before pinning, and record the choice in an ADR.

| Spec module | Starting point |
|---|---|
| `project-factory` | terraform-google-modules/project-factory (stages 0 and 1 pin `~> 18.0`). Application projects: **Hecho** (`modules/app-project`, propio: proyecto + Shared VPC + permisos para la etapa 5; usado por la etapa 4, ADR 0009) |
| `network-hub`, `network-spoke`, `firewall` | Example foundation `3-networks-hub-and-spoke` code + terraform-google-modules/network |
| `hybrid-connectivity` | terraform-google-modules/vpn (HA VPN), cloud-router |
| `gke` | terraform-google-modules/kubernetes-engine (private cluster submodule) |
| `compute-mig` | terraform-google-modules/vm (MIG submodule) |
| `cloud-sql` | terraform-google-modules/sql-db |
| `storage` | terraform-google-modules/cloud-storage |
| `kms` | **Hecho** (`modules/kms`, propio: key ring + llaves + IAM; usado por la etapa 2) |
| `observability` | Example foundation log sinks + monitoring resources |
| `load-balancer`, `cloud-armor` | **Hecho** (`modules/load-balancer` y `modules/cloud-armor`, propios: LB externo global HTTP(S) + política WAF OWASP con rate limit; usados por `modules/app-workloads` en la etapa 5) |
| `backup-dr` | Mejora futura (ADR 0010): hoy los respaldos son los automáticos de Cloud SQL, la réplica DR y el versioning de los buckets |
| `vpc-sc` | Example foundation VPC-SC code, trimmed to the spec's perimeter |
