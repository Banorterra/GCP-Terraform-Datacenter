# Stage 2: security

Corre desde el pipeline como `sa-terraform-security`, prefijo de state `2-security`. Lee las salidas de
`1-org` (`terraform_remote_state`). Todo vive en el proyecto `<prefijo>-c-security` que crea la etapa 1.

## Crea

| Recurso | Para qué | Quién lo usa |
|---|---|---|
| Cloud KMS: un key ring en Querétaro y otro en Dallas, con llaves `storage`, `sql` y `gke` (rotación 90 días) | Cifrado CMEK de buckets, Cloud SQL y GKE. La llave tiene que estar en la misma región que el dato | Etapas 4 y 5 (salida `kms_key_ids`) |
| Secret Manager: `vpn-psk-onprem` y `sql-admin-pass`, replicados en las dos regiones | Que ningún secreto viva en código ni en tfvars (reto) | La etapa 3 lee la PSK de la VPN y la 5 la contraseña de Cloud SQL |
| VPC Service Controls: access policy de la org, access level `pipeline`, perímetro `prod` en **dry-run** | Perímetro para los proyectos de prod con datos sensibles (reto) | La etapa 4 agrega los proyectos de servicio de prod al perímetro |
| IAM de lectura para `security_reader_groups` | El equipo de seguridad ve llaves y metadatos de secretos, nunca el valor | Personas, por grupo (no usuarios sueltos) |

## Decisiones

| Tema | Decisión | Por qué |
|---|---|---|
| Módulo | `modules/kms` (propio), una instancia por región | El reto pide el módulo `kms` con README, ejemplo y prueba |
| Nivel de protección | `SOFTWARE` | 0.06 USD por versión al mes contra 1-2.50 USD de HSM |
| Nombre del key ring | `<prefijo>-c-sec-kr-<región>-<sufijo aleatorio>` | GCP nunca borra key rings ni llaves: sin sufijo, un apply después de un destroy falla con "already exists" |
| Valores de los secretos | `ephemeral "random_password"` + `secret_data_wo` (write-only) | El valor no queda en el plan, ni en el state, ni en los comentarios del PR. Requiere Terraform >= 1.11 (`versions_stage.tf`) |
| Rotar un secreto | Subir `version` del secreto en `var.secrets` | El siguiente apply escribe una versión nueva con otro valor |
| Quién lee cada secreto | Solo la SA de la etapa que lo usa (`secretAccessor` por secreto) | Mínimo privilegio |
| VPC-SC | `vpc_sc_enforce = false` (dry-run) | Un perímetro aplicado sin revisar los logs puede bloquear al pipeline y a los service agents de Google. El reto lo recomienda |
| Servicios restringidos | Storage, BigQuery, Cloud SQL, GKE | Los que guardan datos de prod |
| Proyectos del perímetro | Stage 2 mete el `prod-net-host`; stage 4 agrega los de servicio con `..._perimeter_(dry_run_)resource` | Por eso el perímetro ignora cambios en su lista de recursos |
| Access policy | Se crea si `access_policy_id` está vacío | Una organización solo puede tener una. Si ya existe, poner su número en la variable |

## Permisos que necesita

- Etapa 0 (`sa.tf`): `accesscontextmanager.policyAdmin` en la organización. Ya aplicado.
- Etapa 1 (`stage_access.tf`): `cloudkms.admin` y `secretmanager.admin` en el proyecto de seguridad, y las APIs
  `cloudkms` y `secretmanager` encendidas ahí. **Aplica la etapa 1 con ese cambio antes de la etapa 2.**
- La SA de plan (`sa-terraform-plan-security`) ya tiene `roles/viewer` en la org (etapa 0): no necesita nada más.

## Costo estimado

| Recurso | Cantidad | USD/mes |
|---|---|---|
| Versiones de llave KMS (software) | 6 (3 llaves x 2 regiones) | ~0.36 |
| Versiones de secreto activas | 4 (2 secretos x 2 réplicas) | 0 (la capa gratuita cubre 6) |
| Operaciones KMS / accesos a secretos | pocas | ~0 |
| VPC Service Controls, access policy | | 0 |
| **Total** | | **< 1** |

Cada rotación crea una versión nueva de cada llave (las anteriores siguen cobrando mientras existan): cada 90 días
sube unos 0.36 USD al mes.

## Destroy

`terraform destroy` funciona: programa la destrucción de las versiones de llave (1 día), borra secretos, perímetro,
access level y access policy. Los key rings y las llaves quedan como nombres ocupados en el proyecto (no cuestan).
El equipo decidió no destruir esta etapa.

## Cómo correrla localmente

```bash
cd stages/2-security
cp terraform.tfvars.example terraform.tfvars   # llena org_id, billing_account, state_bucket

terraform init -backend-config="bucket=$(cd ../0-bootstrap && terraform output -raw state_bucket)"

export GOOGLE_IMPERSONATE_SERVICE_ACCOUNT="$(
  cd ../0-bootstrap && terraform output -json stage_service_accounts | jq -r .security
)"

terraform plan -out tfplan
terraform test     # pruebas con mock provider, no toca GCP
```

## Referencia generada

Las tablas de abajo las genera `scripts/docs.sh` (terraform-docs). No las edites a mano.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.11 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 6.0 |
| <a name="requirement_google-beta"></a> [google-beta](#requirement\_google-beta) | ~> 6.0 |
| <a name="requirement_random"></a> [random](#requirement\_random) | ~> 3.7 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_google"></a> [google](#provider\_google) | 6.50.0 |
| <a name="provider_random"></a> [random](#provider\_random) | 3.9.1 |
| <a name="provider_terraform"></a> [terraform](#provider\_terraform) | n/a |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_kms"></a> [kms](#module\_kms) | ../../modules/kms | n/a |

## Resources

| Name | Type |
|------|------|
| [google_access_context_manager_access_level.pipeline](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/access_context_manager_access_level) | resource |
| [google_access_context_manager_access_policy.org](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/access_context_manager_access_policy) | resource |
| [google_access_context_manager_service_perimeter.prod](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/access_context_manager_service_perimeter) | resource |
| [google_access_context_manager_service_perimeter_dry_run_resource.prod](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/access_context_manager_service_perimeter_dry_run_resource) | resource |
| [google_access_context_manager_service_perimeter_resource.prod](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/access_context_manager_service_perimeter_resource) | resource |
| [google_secret_manager_secret.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret) | resource |
| [google_secret_manager_secret_iam_member.accessor](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret_iam_member) | resource |
| [google_secret_manager_secret_iam_member.plan_accessor](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret_iam_member) | resource |
| [google_secret_manager_secret_iam_member.viewer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret_iam_member) | resource |
| [google_secret_manager_secret_version.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/secret_manager_secret_version) | resource |
| [random_id.kms_suffix](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/id) | resource |
| [terraform_remote_state.org](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/data-sources/remote_state) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_billing_account"></a> [billing\_account](#input\_billing\_account) | Billing account ID, format XXXXXX-XXXXXX-XXXXXX. | `string` | n/a | yes |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment: dev, qa or prod; use shared for single-instance stages (1-org, 2-security). | `string` | n/a | yes |
| <a name="input_org_id"></a> [org\_id](#input\_org\_id) | Numeric ID of the GCP organization. | `string` | n/a | yes |
| <a name="input_pipeline_sa_project_id"></a> [pipeline\_sa\_project\_id](#input\_pipeline\_sa\_project\_id) | Project ID of stage 0's seed project, where the pipeline service accounts live (sa-terraform-<stage>@<this>.iam.gserviceaccount.com). | `string` | n/a | yes |
| <a name="input_state_bucket"></a> [state\_bucket](#input\_state\_bucket) | Terraform state bucket (output state\_bucket of 0-bootstrap), used by terraform\_remote\_state. | `string` | n/a | yes |
| <a name="input_access_policy_id"></a> [access\_policy\_id](#input\_access\_policy\_id) | Number of an existing organization access policy. Empty: this stage creates it (an org can only have one). | `string` | `""` | no |
| <a name="input_dr_region"></a> [dr\_region](#input\_dr\_region) | Disaster-recovery region. | `string` | `"us-south1"` | no |
| <a name="input_kms_destroy_scheduled_duration"></a> [kms\_destroy\_scheduled\_duration](#input\_kms\_destroy\_scheduled\_duration) | Delay before a destroyed key version is gone for good. 1 day (the minimum) in the sandbox. | `string` | `"86400s"` | no |
| <a name="input_kms_keys"></a> [kms\_keys](#input\_kms\_keys) | Keys created in each key ring (primary and DR region). One per kind of data that later stages encrypt with CMEK. | `list(string)` | <pre>[<br/>  "storage",<br/>  "sql",<br/>  "gke"<br/>]</pre> | no |
| <a name="input_kms_protection_level"></a> [kms\_protection\_level](#input\_kms\_protection\_level) | SOFTWARE (0.06 USD per key version per month) or HSM (1-2.50 USD). SOFTWARE in the sandbox. | `string` | `"SOFTWARE"` | no |
| <a name="input_kms_rotation_period"></a> [kms\_rotation\_period](#input\_kms\_rotation\_period) | Automatic rotation of every key. Spec: 90 days (7776000s). | `string` | `"7776000s"` | no |
| <a name="input_labels"></a> [labels](#input\_labels) | Common labels. Values must be lowercase letters, digits, '\_' or '-' (GCP rule): ti-001, not TI-001. | `map(string)` | `{}` | no |
| <a name="input_primary_region"></a> [primary\_region](#input\_primary\_region) | Primary region. | `string` | `"northamerica-south1"` | no |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short company prefix used in resource names. Must match stages 0 and 1. | `string` | `"bnt"` | no |
| <a name="input_secrets"></a> [secrets](#input\_secrets) | Secrets generated by this stage, by short name. The value is random and never stored in the plan or state.<br/>  app       label of the secret<br/>  accessors stages whose pipeline SA may read the value (org, security, networks, projects, workloads)<br/>  plan\_accessors stages whose READ-ONLY plan SA may also read it: only for a secret a root reads at plan<br/>            time (a data source), so its PR plans can run. The plan SA never writes anything.<br/>  length    / special: shape of the generated value<br/>  version   bump it to rotate (writes a new version with a new random value) | <pre>map(object({<br/>    app            = string<br/>    accessors      = list(string)<br/>    plan_accessors = optional(list(string), [])<br/>    length         = optional(number, 32)<br/>    special        = optional(bool, false)<br/>    version        = optional(number, 1)<br/>  }))</pre> | <pre>{<br/>  "sql-admin-pass": {<br/>    "accessors": [<br/>      "workloads"<br/>    ],<br/>    "app": "cloud-sql"<br/>  },<br/>  "vpn-psk-onprem": {<br/>    "accessors": [<br/>      "networks"<br/>    ],<br/>    "app": "hybrid-connectivity",<br/>    "plan_accessors": [<br/>      "networks"<br/>    ]<br/>  }<br/>}</pre> | no |
| <a name="input_security_reader_groups"></a> [security\_reader\_groups](#input\_security\_reader\_groups) | Groups (emails, without the group: prefix) that may SEE keys and secret metadata, never secret values. People go in groups, not in IAM (spec). | `list(string)` | `[]` | no |
| <a name="input_vpc_sc_enforce"></a> [vpc\_sc\_enforce](#input\_vpc\_sc\_enforce) | false: the perimeter is dry-run only (logs violations, blocks nothing). Set true only after reading the dry-run logs. | `bool` | `false` | no |
| <a name="input_vpc_sc_restricted_services"></a> [vpc\_sc\_restricted\_services](#input\_vpc\_sc\_restricted\_services) | APIs protected by the prod perimeter. | `list(string)` | <pre>[<br/>  "storage.googleapis.com",<br/>  "bigquery.googleapis.com",<br/>  "sqladmin.googleapis.com",<br/>  "container.googleapis.com"<br/>]</pre> | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_access_policy_id"></a> [access\_policy\_id](#output\_access\_policy\_id) | Number of the organization access policy. |
| <a name="output_kms_key_ids"></a> [kms\_key\_ids](#output\_kms\_key\_ids) | CMEK key IDs by region role and key name, for example kms\_key\_ids.primary.storage. |
| <a name="output_kms_keyring_ids"></a> [kms\_keyring\_ids](#output\_kms\_keyring\_ids) | Key ring ID by region role (primary, dr). |
| <a name="output_secret_ids"></a> [secret\_ids](#output\_secret\_ids) | Secret ID (projects/<project>/secrets/<name>) by short name. Read the value with the google\_secret\_manager\_secret\_version data source. |
| <a name="output_security_project_id"></a> [security\_project\_id](#output\_security\_project\_id) | Project that holds the keys and secrets. |
| <a name="output_vpc_sc_enforced"></a> [vpc\_sc\_enforced](#output\_vpc\_sc\_enforced) | false while the perimeter is dry-run only. |
| <a name="output_vpc_sc_perimeter_name"></a> [vpc\_sc\_perimeter\_name](#output\_vpc\_sc\_perimeter\_name) | Full name of the prod perimeter. Stage 4 adds prod service projects to it. |
<!-- END_TF_DOCS -->
