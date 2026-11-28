# Stage 1: org

Referencia: `terraform-example-foundation/1-org`. Corre desde el pipeline como `sa-terraform-org`,
prefijo de state `1-org` en el bucket de la etapa 0. No lee el estado de la etapa 0: todo llega por variables.

Crea los folders `common`, `dev`, `qa` y `prod`; los proyectos `net-hub` y `security` (nombre visible
`bnt-c-security-logs-backup`: llaves, secrets, bucket de auditoría y respaldos, ADR 0008) en `common`, más
`logging` mientras se retira; un proyecto de red spoke (`<prefijo>-<env>-net-host`) por entorno; las políticas de
organización; el sink de auditoría; las notificaciones de SCC y los presupuestos.

## Decisiones

| Tema | Decisión | Por qué |
|---|---|---|
| Org Policy API | **v2** (`google_org_policy_policy`) | API actual de GCP (condiciones, dry-run). Requiere `orgpolicy.googleapis.com` en el proyecto seed (etapa 0) |
| Módulos | `terraform-google-modules/project-factory/google ~> 18.0`, inline | Mismo pin que la etapa 0. Wrappers en `modules/` quedan para después |
| Folders | `common` + `dev` + `qa` + `prod` bajo el mismo padre que la etapa 0 | Igual al reto y al diagrama 1. No hay folder `network` aparte (el hub vive en `common`) |
| Proyecto de red por entorno | `<prefijo>-<env>-net-host` | El reto pide "un proyecto de red spoke" por entorno; es el host de la Shared VPC del entorno (diagrama 2) |
| Cuenta de servicio por proyecto | No se crea (`create_project_sa = false`) | Nadie la usa y el reto no la pide |
| Regiones permitidas | `in:northamerica-south1-locations` + `in:us-south1-locations` | ADR 0005: Querétaro primaria, Dallas DR |
| Políticas de organización | Sin llaves de SA, sin IPs externas en VMs, Shielded VM, OS Login, sin red default, buckets uniformes y sin acceso público, Cloud SQL sin IP pública, IAM solo para principales de la organización | Lo que pide el reto más el endurecimiento del example foundation |
| IAM solo para la organización | `iam.allowedPolicyMemberDomains` con el customer ID de Cloud Identity y el principal set de la organización | El principal set deja pasar cuentas de servicio, service agents (por ejemplo el de SCC) y el pool de GitHub |
| Retención de auditoría | **Bloqueada**, 1 día en el sandbox | El reto pide retención bloqueada. Con 1 día el bloqueo es real pero se puede destruir al terminar. Al bloquear, GCS pone un *lien* en el proyecto del bucket hasta que el bucket se borra. El bucket vive en `security` (ADR 0008) |
| Borrado | `folder_deletion_protection = false`, `project_deletion_policy = "DELETE"` | Sandbox con crédito limitado: tiene que funcionar `terraform destroy` |
| Cuentas de facturación | La principal (`TF_VAR_billing_account`) más las de `extra_billing_accounts`; `project_billing` dice cuál paga cada proyecto o `"none"` | Una cuenta de prueba solo liga 3 proyectos (ADR 0007) |
| Presupuestos | Uno por cuenta de facturación (su crédito, en su moneda) + uno por proyecto con billing, con `EXCLUDE_ALL_CREDITS` | Con `INCLUDE_ALL_CREDITS` el crédito de prueba deja el costo en 0 y nunca hay alertas |
| Avisos | Correos de `ALERT_EMAILS` (secret de GitHub) como canales de Monitoring de los presupuestos | Los buzones `@banorterra.com` no se leen. Es secret para que los correos no salgan en el repo público ni en los planes. No usamos Essential Contacts: la org trae la restricción administrada `essentialcontacts.managed.allowedContactDomains`, que solo deja contactos `@banorterra.com` |
| Políticas que ya existían | `imports.tf` adopta 4 políticas que Google crea en orgs nuevas (secure by default) | Crearlas daba 409 "already exists"; importarlas deja una sola fuente de verdad |
| Acceso de etapas siguientes | `stage_access.tf`: `cloudkms.admin` y `secretmanager.admin` a `sa-terraform-security` solo en el proyecto `security`, y sus APIs encendidas en `projects.tf` (solo si el proyecto tiene billing) | La etapa 0 no podía dar roles en proyectos que aún no existían. Necesita `pipeline_sa_project_id` (proyecto seed) |

## Variables

Los valores del equipo que no son secretos están en `terraform.auto.tfvars` (se commitea). El pipeline pasa
`org_id`, `billing_account`, `state_bucket` y `environment` como `TF_VAR_*`, y `alert_emails` desde el
secret `ALERT_EMAILS` (lista JSON, por ejemplo `["alguien@example.com"]`).

## Antes del primer apply

1. Activar Security Command Center (nivel Standard) en la organización. La notificación de hallazgos
   necesita la identidad `service-org-<org_id>@security-center-api.iam.gserviceaccount.com`, que solo existe
   con SCC activado.
2. Aplicar la etapa 0 localmente para habilitar `orgpolicy.googleapis.com` en el proyecto seed.
3. Crear el secret `ALERT_EMAILS` en GitHub (Settings > Secrets and variables > Actions > Secrets).
4. Revisar que la cuenta de facturación permita ligar 7 proyectos más.

## Pasos manuales que quedan fuera de Terraform

- **Exportación de facturación a BigQuery.** Google no tiene API para activarla; se hace en la consola
  (Billing > Billing export) apuntando a un dataset de BigQuery en una región permitida.

## Cómo correrla localmente

```bash
cd stages/1-org
cp terraform.tfvars.example terraform.tfvars   # llena org_id, billing_account, state_bucket, alert_emails

terraform init -backend-config="bucket=$(cd ../0-bootstrap && terraform output -raw state_bucket)"

# Impersonar la SA de la etapa, como el pipeline
export GOOGLE_IMPERSONATE_SERVICE_ACCOUNT="$(
  cd ../0-bootstrap && terraform output -json stage_service_accounts | jq -r .org
)"

terraform plan -out tfplan
terraform apply tfplan
```

Validación sin credenciales: `terraform fmt -check`, `terraform validate`, `terraform test` (usa
`mock_provider`).

`.terraform.lock.hcl` fija los providers (los mismos que la etapa 0) con hashes para linux, darwin y windows.

## Referencia generada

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
| <a name="module_common_projects"></a> [common\_projects](#module\_common\_projects) | terraform-google-modules/project-factory/google | ~> 18.0 |
| <a name="module_net_host_projects"></a> [net\_host\_projects](#module\_net\_host\_projects) | terraform-google-modules/project-factory/google | ~> 18.0 |

## Resources

| Name | Type |
|------|------|
| [google_billing_budget.project](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/billing_budget) | resource |
| [google_billing_budget.total](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/billing_budget) | resource |
| [google_folder.env](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/folder) | resource |
| [google_folder_iam_member.viewer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/folder_iam_member) | resource |
| [google_logging_organization_sink.audit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/logging_organization_sink) | resource |
| [google_monitoring_notification_channel.email_security](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/monitoring_notification_channel) | resource |
| [google_org_policy_policy.allowed_policy_member_domains](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/org_policy_policy) | resource |
| [google_org_policy_policy.boolean_enforce](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/org_policy_policy) | resource |
| [google_org_policy_policy.resource_locations](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/org_policy_policy) | resource |
| [google_org_policy_policy.vm_external_ip](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/org_policy_policy) | resource |
| [google_organization_iam_member.vpc_sc_reader](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/organization_iam_member) | resource |
| [google_project_iam_member.security_reader](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.stage_access](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_pubsub_topic.scc_findings](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/pubsub_topic) | resource |
| [google_pubsub_topic_iam_member.scc_publisher](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/pubsub_topic_iam_member) | resource |
| [google_scc_v2_organization_notification_config.all_findings](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/scc_v2_organization_notification_config) | resource |
| [google_storage_bucket.audit](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket) | resource |
| [google_storage_bucket.audit_logs](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket) | resource |
| [google_storage_bucket_iam_member.audit_sink_writer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |
| [google_storage_bucket_iam_member.audit_sink_writer_security](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/storage_bucket_iam_member) | resource |
| [google_logging_organization_settings.org](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/logging_organization_settings) | data source |
| [google_organization.org](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/organization) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_billing_account"></a> [billing\_account](#input\_billing\_account) | Billing account ID, format XXXXXX-XXXXXX-XXXXXX. | `string` | n/a | yes |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment: dev, qa or prod; use shared for single-instance stages (1-org, 2-security). | `string` | n/a | yes |
| <a name="input_org_id"></a> [org\_id](#input\_org\_id) | Numeric ID of the GCP organization. | `string` | n/a | yes |
| <a name="input_pipeline_sa_project_id"></a> [pipeline\_sa\_project\_id](#input\_pipeline\_sa\_project\_id) | Project ID of stage 0's seed project, where the pipeline service accounts live (sa-terraform-<stage>@<this>.iam.gserviceaccount.com). Used to give later stages access to the projects created here. | `string` | n/a | yes |
| <a name="input_state_bucket"></a> [state\_bucket](#input\_state\_bucket) | Terraform state bucket (output state\_bucket of 0-bootstrap), used by terraform\_remote\_state. | `string` | n/a | yes |
| <a name="input_alert_emails"></a> [alert\_emails](#input\_alert\_emails) | Emails that receive budget alerts and Google's essential notifications. Pass it from the ALERT\_EMAILS GitHub secret (JSON list); it is sensitive so it never shows in plans or PR comments. | `list(string)` | `[]` | no |
| <a name="input_audit_log_filter"></a> [audit\_log\_filter](#input\_audit\_log\_filter) | Log filter for the organization-level audit sink. Defaults to Admin Activity, Data Access, System Event and Policy Denied (VPC Service Controls violations, including dry-run, and org policy denials). | `string` | `"logName:\"logs/cloudaudit.googleapis.com%2Factivity\" OR\nlogName:\"logs/cloudaudit.googleapis.com%2Fdata_access\" OR\nlogName:\"logs/cloudaudit.googleapis.com%2Fsystem_event\" OR\nlogName:\"logs/cloudaudit.googleapis.com%2Fpolicy\"\n"` | no |
| <a name="input_audit_log_retention_days"></a> [audit\_log\_retention\_days](#input\_audit\_log\_retention\_days) | Retention, in days, of the audit log bucket. 1 in the sandbox: the lock is real but objects can be deleted a day later. A production org would use 365 or more. | `number` | `1` | no |
| <a name="input_audit_log_retention_locked"></a> [audit\_log\_retention\_locked](#input\_audit\_log\_retention\_locked) | Lock the retention policy on the audit log bucket (spec: locked retention). Locking is IRREVERSIBLE: the period can never be shortened, and GCS puts a lien on the logging project until the bucket is deleted. | `bool` | `true` | no |
| <a name="input_budget_currency"></a> [budget\_currency](#input\_budget\_currency) | ISO 4217 currency code for budgets. Must match the billing account's currency. | `string` | `"USD"` | no |
| <a name="input_budget_project_monthly_amount"></a> [budget\_project\_monthly\_amount](#input\_budget\_project\_monthly\_amount) | Monthly budget, in whole currency units, for each project this stage creates. | `number` | `10` | no |
| <a name="input_budget_total_amount"></a> [budget\_total\_amount](#input\_budget\_total\_amount) | Budget for the whole billing account, in whole currency units. Matches the team's free-trial credit. | `number` | `300` | no |
| <a name="input_dr_region"></a> [dr\_region](#input\_dr\_region) | Disaster-recovery region. | `string` | `"us-south1"` | no |
| <a name="input_extra_billing_accounts"></a> [extra\_billing\_accounts](#input\_extra\_billing\_accounts) | More billing accounts, besides var.billing\_account (key "main"), for the projects of this stage.<br/>Each free-trial billing account can only have 3 projects with billing, so the team spreads projects<br/>over several accounts. Key: short alias used in var.project\_billing. currency must be the account's<br/>currency (budgets fail otherwise); budget\_total and budget\_project are in that currency. | <pre>map(object({<br/>    id             = string<br/>    currency       = string<br/>    budget_total   = number<br/>    budget_project = number<br/>  }))</pre> | `{}` | no |
| <a name="input_folder_deletion_protection"></a> [folder\_deletion\_protection](#input\_folder\_deletion\_protection) | Prevent Terraform from destroying the top-level folders (common/dev/qa/prod). false in the sandbox so terraform destroy works. | `bool` | `false` | no |
| <a name="input_folder_viewer_groups"></a> [folder\_viewer\_groups](#input\_folder\_viewer\_groups) | Groups (email, without the group: prefix) with read-only access (roles/viewer) to the common, dev, qa and prod folders and everything in them, and with read access to VPC Service Controls. Spec: humans read, the pipeline changes. | `list(string)` | `[]` | no |
| <a name="input_labels"></a> [labels](#input\_labels) | Common labels. Values must be lowercase letters, digits, '\_' or '-' (GCP rule): ti-001, not TI-001. | `map(string)` | `{}` | no |
| <a name="input_parent_folder"></a> [parent\_folder](#input\_parent\_folder) | Optional numeric folder ID. Must match stage 0's parent\_folder: when non-empty the folders created here hang off that folder, otherwise off the organization root. | `string` | `""` | no |
| <a name="input_primary_region"></a> [primary\_region](#input\_primary\_region) | Primary region. | `string` | `"northamerica-south1"` | no |
| <a name="input_project_billing"></a> [project\_billing](#input\_project\_billing) | Which billing account each project of this stage uses, by project key (c-net-hub, c-logging,<br/>c-security, dev-net-host, qa-net-host, prod-net-host). Value: "main", an alias from<br/>var.extra\_billing\_accounts, or "none" for a project without billing (it can only use free APIs).<br/>Projects not listed use "main". | `map(string)` | `{}` | no |
| <a name="input_project_deletion_policy"></a> [project\_deletion\_policy](#input\_project\_deletion\_policy) | Deletion policy for projects created here (PREVENT or DELETE). DELETE in the sandbox so terraform destroy works. | `string` | `"DELETE"` | no |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short company prefix used in project IDs (spec naming: <empresa>-<entorno>-<dominio>-<recurso>). Must match stage 0's project\_prefix. | `string` | `"bnt"` | no |
| <a name="input_scc_notification_filter"></a> [scc\_notification\_filter](#input\_scc\_notification\_filter) | SCC findings filter. Default: all ACTIVE findings on create. | `string` | `"state = \"ACTIVE\""` | no |
| <a name="input_security_reader_groups"></a> [security\_reader\_groups](#input\_security\_reader\_groups) | Groups (email, without the group: prefix) that list KMS keys and secrets in the security project (never secret values). Same groups as security\_reader\_groups in 2-security. | `list(string)` | `[]` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_audit_log_bucket"></a> [audit\_log\_bucket](#output\_audit\_log\_bucket) | GCS bucket that receives the organization-level audit log sink. |
| <a name="output_audit_log_sink_writer"></a> [audit\_log\_sink\_writer](#output\_audit\_log\_sink\_writer) | Writer identity of the organization audit sink. Grant it extra access in stages that create their own destinations. |
| <a name="output_common_project_ids"></a> [common\_project\_ids](#output\_common\_project\_ids) | Project ID per common-folder project (net-hub, security; logging until it is retired, ADR 0008). |
| <a name="output_common_project_numbers"></a> [common\_project\_numbers](#output\_common\_project\_numbers) | Project number per common-folder project. Useful for IAM principals that only accept numbers. |
| <a name="output_folder_ids"></a> [folder\_ids](#output\_folder\_ids) | Folder ID per name (common, dev, qa, prod). |
| <a name="output_net_host_project_ids"></a> [net\_host\_project\_ids](#output\_net\_host\_project\_ids) | Network host project ID per environment (dev, qa, prod). Stage 3 enables Shared VPC on these. |
| <a name="output_net_host_project_numbers"></a> [net\_host\_project\_numbers](#output\_net\_host\_project\_numbers) | Network host project number per environment. Stage 2 puts the prod one in the VPC-SC perimeter (perimeters take project numbers). |
| <a name="output_org_policy_names"></a> [org\_policy\_names](#output\_org\_policy\_names) | Names of the organization policies managed by this stage. Useful for drift inspection. |
| <a name="output_scc_findings_topic"></a> [scc\_findings\_topic](#output\_scc\_findings\_topic) | Pub/Sub topic (ID form) that receives every SCC finding for the org. |
<!-- END_TF_DOCS -->
