# Stage 0: bootstrap

Referencia: `terraform-example-foundation/0-bootstrap`. Es la única etapa que se aplica a mano (con una cuenta de
administrador de la organización); las demás corren desde GitHub Actions.

Crea el folder `bootstrap`, el proyecto seed (con el bucket de state de todas las etapas), el proyecto de CI/CD con
Workload Identity Federation para GitHub Actions y una cuenta de servicio por etapa (`org`, `security`, `networks`,
`projects`, `workloads`), cada una con acceso solo a su prefijo del bucket de state.

Las tablas de abajo las genera `scripts/docs.sh` (terraform-docs). No las edites a mano.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 6.0 |
| <a name="requirement_google-beta"></a> [google-beta](#requirement\_google-beta) | ~> 6.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_google"></a> [google](#provider\_google) | 6.50.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_cicd"></a> [cicd](#module\_cicd) | terraform-google-modules/project-factory/google | ~> 18.0 |
| <a name="module_gh_oidc"></a> [gh\_oidc](#module\_gh\_oidc) | terraform-google-modules/github-actions-runners/google//modules/gh-oidc | ~> 5.1 |
| <a name="module_seed_bootstrap"></a> [seed\_bootstrap](#module\_seed\_bootstrap) | terraform-google-modules/bootstrap/google | ~> 13.0 |

## Resources

| Name | Type |
|------|------|
| [google_billing_account_iam_member.billing_user](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/billing_account_iam_member) | resource |
| [google_billing_account_iam_member.org_billing_sink](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/billing_account_iam_member) | resource |
| [google_billing_account_iam_member.org_costs_manager](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/billing_account_iam_member) | resource |
| [google_billing_account_iam_member.plan_billing_viewer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/billing_account_iam_member) | resource |
| [google_folder.bootstrap](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/folder) | resource |
| [google_folder_iam_member.parent_level_folder](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/folder_iam_member) | resource |
| [google_organization_iam_member.org_level](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_organization_iam_member.parent_level_org](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_organization_iam_member.plan_org](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_project_iam_member.cicd_bootstrap_sa](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.org_admins_viewer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.seed_bootstrap_sa](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_service_account.plan](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account) | resource |
| [google_service_account.stage](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account) | resource |
| [google_service_account_iam_member.self_impersonate](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_account_iam_member) | resource |
| [google_storage_bucket_iam_member.plan_state_read](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |
| [google_storage_bucket_iam_member.plan_upstream_state_read](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |
| [google_storage_bucket_iam_member.stage_state](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |
| [google_storage_bucket_iam_member.stage_upstream_state_read](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |
| [google_project.seed_project](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/project) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_billing_account"></a> [billing\_account](#input\_billing\_account) | Billing account ID, format XXXXXX-XXXXXX-XXXXXX. | `string` | n/a | yes |
| <a name="input_github_owner"></a> [github\_owner](#input\_github\_owner) | GitHub organization or user that owns the repository. | `string` | n/a | yes |
| <a name="input_group_billing_admins"></a> [group\_billing\_admins](#input\_group\_billing\_admins) | Email of the existing group for billing admins. | `string` | n/a | yes |
| <a name="input_group_org_admins"></a> [group\_org\_admins](#input\_group\_org\_admins) | Email of the existing Cloud Identity / Workspace group for organization admins. | `string` | n/a | yes |
| <a name="input_labels"></a> [labels](#input\_labels) | Common labels. Must include owner and cost\_center; env, app and managed\_by are set by the code. GCP label values must be lowercase letters, digits, '\_' or '-'. | `map(string)` | n/a | yes |
| <a name="input_org_id"></a> [org\_id](#input\_org\_id) | Numeric ID of the GCP organization. | `string` | n/a | yes |
| <a name="input_bucket_force_destroy"></a> [bucket\_force\_destroy](#input\_bucket\_force\_destroy) | Allow Terraform to delete the state bucket even if it has objects. Keep false outside a throwaway sandbox. | `bool` | `false` | no |
| <a name="input_bucket_tfstate_kms_force_destroy"></a> [bucket\_tfstate\_kms\_force\_destroy](#input\_bucket\_tfstate\_kms\_force\_destroy) | Allow Terraform to destroy the KMS key that encrypts the state bucket. Keep false outside a throwaway sandbox. | `bool` | `false` | no |
| <a name="input_cicd_billing"></a> [cicd\_billing](#input\_cicd\_billing) | Link the CI/CD project to var.billing\_account. It only holds the Workload Identity pool (IAM, STS and IAM Credentials are free), so it runs without billing and frees a slot on the free-trial account (ADR 0007). | `bool` | `false` | no |
| <a name="input_dr_region"></a> [dr\_region](#input\_dr\_region) | Disaster-recovery region (ADR 0005: us-south1, Dallas). Not used by stage 0 itself; kept here so every stage shares the same names. | `string` | `"us-south1"` | no |
| <a name="input_folder_deletion_protection"></a> [folder\_deletion\_protection](#input\_folder\_deletion\_protection) | Prevent Terraform from destroying the bootstrap folder. | `bool` | `true` | no |
| <a name="input_github_repo"></a> [github\_repo](#input\_github\_repo) | Repository that holds this code (the spec uses a single repo for all stages). Must match the name on GitHub exactly: Workload Identity trusts only this owner/repo. | `string` | `"GCP-Terraform-Datacenter"` | no |
| <a name="input_parent_folder"></a> [parent\_folder](#input\_parent\_folder) | Optional numeric folder ID. When set, everything is created under that folder instead of the organization root (useful for a sandbox inside an existing org). | `string` | `""` | no |
| <a name="input_primary_region"></a> [primary\_region](#input\_primary\_region) | Primary region (ADR 0005: northamerica-south1, Queretaro). Hosts the state bucket and its KMS key. | `string` | `"northamerica-south1"` | no |
| <a name="input_project_deletion_policy"></a> [project\_deletion\_policy](#input\_project\_deletion\_policy) | Deletion policy for the bootstrap projects (PREVENT or DELETE). | `string` | `"PREVENT"` | no |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short company prefix used in project IDs (spec naming: <empresa>-<entorno>-<dominio>-<recurso>). The example foundation limits it to 3 characters because project IDs max out at 30. | `string` | `"dc"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_cicd_project_id"></a> [cicd\_project\_id](#output\_cicd\_project\_id) | Project that holds the Workload Identity pool used by GitHub Actions. |
| <a name="output_github_repository_variables"></a> [github\_repository\_variables](#output\_github\_repository\_variables) | None of these are secrets. Create them as repository variables (Settings > Secrets and variables > Actions > Variables) before running the workflows. |
| <a name="output_seed_project_id"></a> [seed\_project\_id](#output\_seed\_project\_id) | Project that holds the state bucket and the stage service accounts. |
| <a name="output_stage_service_accounts"></a> [stage\_service\_accounts](#output\_stage\_service\_accounts) | Service account email per stage. |
| <a name="output_state_bucket"></a> [state\_bucket](#output\_state\_bucket) | GCS bucket for Terraform state (pass it to every stage: terraform init -backend-config=bucket=...). |
| <a name="output_wif_provider_name"></a> [wif\_provider\_name](#output\_wif\_provider\_name) | Full resource name of the Workload Identity provider. |
<!-- END_TF_DOCS -->
