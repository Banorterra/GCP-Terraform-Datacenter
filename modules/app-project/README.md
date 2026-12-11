# Module: app-project

One application (service) project, attached to the Shared VPC of its environment and ready for stage 5:

- The project, in the environment folder, with a random 4-character suffix in its ID (`bnt-dev-app-a1b2`). GCP
  keeps a deleted project ID reserved for 30 days, so without the suffix the stage could not be destroyed and
  created again the same week.
- Its APIs, attached as a Shared VPC service project of the host project of stage 3.
- `roles/compute.networkUser` on the subnet for the Google APIs agent, the GKE agent and the Cloud Run agent
  (Direct VPC egress), and on the host project
  for the stage 5 account (Cloud SQL, Filestore and Memorystore with private IP attach to the VPC, not a subnet).
- GKE in a Shared VPC: its agent gets Host Service Agent User (and, by default, Security Admin for the health check
  firewall rules) in the host project.
- The stage 5 account (`sa-terraform-workloads`) gets only the roles its components need, in this project.
- CMEK: each service agent can use the stage 2 key of its purpose (storage, sql, gke). The `sql` key is the key of
  the databases: the Cloud SQL agent and the Memorystore agent both get it.
- The Cloud SQL, Memorystore and Cloud Run agents are created with `google_project_service_identity` and a 60 s
  wait (`time_sleep`), because IAM takes a moment to know a new agent.
- prod: the project joins the VPC-SC perimeter (dry-run, and enforced too when stage 2 enforces it).

AWS analogy: a workload account of AWS Organizations that receives a subnet shared through RAM from the network
account. The VPC, routes and firewall stay in the host project; this project only puts resources in the subnet.

Why not `terraform-google-modules/project-factory`, as stage 1 does: the Shared VPC part of that module hides
which account gets which role, and this module is what the team explains in the review. It is small enough to
read in one sitting and its tests run offline with mock providers.

Example: [examples/basic](examples/basic). Tests: `terraform test` from this folder (mock providers).

Regenerate the tables below with `scripts/docs.sh` (terraform-docs, config in `.terraform-docs.yml`).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 6.0 |
| <a name="requirement_google-beta"></a> [google-beta](#requirement\_google-beta) | ~> 6.0 |
| <a name="requirement_random"></a> [random](#requirement\_random) | ~> 3.7 |
| <a name="requirement_time"></a> [time](#requirement\_time) | ~> 0.12 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_google"></a> [google](#provider\_google) | ~> 6.0 |
| <a name="provider_google-beta"></a> [google-beta](#provider\_google-beta) | ~> 6.0 |
| <a name="provider_random"></a> [random](#provider\_random) | ~> 3.7 |
| <a name="provider_time"></a> [time](#provider\_time) | ~> 0.12 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [google-beta_google_project_service_identity.sql](https://registry.terraform.io/providers/hashicorp/google-beta/latest/docs/resources/google_project_service_identity) | resource |
| [google_access_context_manager_service_perimeter_dry_run_resource.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/access_context_manager_service_perimeter_dry_run_resource) | resource |
| [google_access_context_manager_service_perimeter_resource.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/access_context_manager_service_perimeter_resource) | resource |
| [google_compute_shared_vpc_service_project.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_shared_vpc_service_project) | resource |
| [google_compute_subnetwork_iam_member.network_user](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_subnetwork_iam_member) | resource |
| [google_kms_crypto_key_iam_member.cmek](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/kms_crypto_key_iam_member) | resource |
| [google_project.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project) | resource |
| [google_project_iam_member.gke_host_agent_user](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.gke_host_firewall](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.viewer](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.workloads](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_iam_member.workloads_host_network_user](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_iam_member) | resource |
| [google_project_service.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/project_service) | resource |
| [random_id.suffix](https://registry.terraform.io/providers/hashicorp/random/latest/docs/resources/id) | resource |
| [time_sleep.sql_agent](https://registry.terraform.io/providers/hashicorp/time/latest/docs/resources/sleep) | resource |
| [google_storage_project_service_account.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/storage_project_service_account) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_billing_account"></a> [billing\_account](#input\_billing\_account) | Billing account that pays for the project, format XXXXXX-XXXXXX-XXXXXX. The stage 4 service account needs Billing Account User on it. | `string` | n/a | yes |
| <a name="input_folder_id"></a> [folder\_id](#input\_folder\_id) | Folder of the environment, as folders/<number> (output folder\_ids of stage 1). | `string` | n/a | yes |
| <a name="input_host_project_id"></a> [host\_project\_id](#input\_host\_project\_id) | Shared VPC host project of the environment (output host\_project\_id of 3-networks/<env>). | `string` | n/a | yes |
| <a name="input_name"></a> [name](#input\_name) | Display name of the project, <prefix>-<env>-<app> (for example bnt-dev-app). The project ID adds a random 4-character suffix. | `string` | n/a | yes |
| <a name="input_subnet_self_link"></a> [subnet\_self\_link](#input\_subnet\_self\_link) | Subnet of the Shared VPC the project may use (output subnet\_self\_link of 3-networks/<env>). | `string` | n/a | yes |
| <a name="input_workloads_sa"></a> [workloads\_sa](#input\_workloads\_sa) | Email of the stage 5 service account (sa-terraform-workloads), which deploys into this project. | `string` | n/a | yes |
| <a name="input_apis"></a> [apis](#input\_apis) | APIs to enable in the project. compute.googleapis.com is always added (Shared VPC needs it). | `list(string)` | `[]` | no |
| <a name="input_cmek_keys"></a> [cmek\_keys](#input\_cmek\_keys) | CMEK keys the project's service agents may use, by purpose: storage, sql or gke (outputs kms\_key\_ids of stage 2). Each purpose gets its own service agents. | `map(list(string))` | `{}` | no |
| <a name="input_deletion_policy"></a> [deletion\_policy](#input\_deletion\_policy) | PREVENT, DELETE or ABANDON. DELETE in the sandbox so the stage can be destroyed. | `string` | `"DELETE"` | no |
| <a name="input_grant_gke_firewall_admin"></a> [grant\_gke\_firewall\_admin](#input\_grant\_gke\_firewall\_admin) | Let the GKE service agent manage firewall rules in the host project (needed for GKE load balancer health checks in a Shared VPC). | `bool` | `true` | no |
| <a name="input_labels"></a> [labels](#input\_labels) | Labels of the project (the spec's mandatory ones: env, app, owner, cost\_center, managed\_by). | `map(string)` | `{}` | no |
| <a name="input_viewer_groups"></a> [viewer\_groups](#input\_viewer\_groups) | Groups that can see the project (spec: people read, the pipeline changes). | `list(string)` | `[]` | no |
| <a name="input_vpc_sc_enforced"></a> [vpc\_sc\_enforced](#input\_vpc\_sc\_enforced) | true adds the project to the enforced config of the perimeter too, not only the dry-run one (output vpc\_sc\_enforced of stage 2). | `bool` | `false` | no |
| <a name="input_vpc_sc_perimeter_name"></a> [vpc\_sc\_perimeter\_name](#input\_vpc\_sc\_perimeter\_name) | VPC-SC perimeter to put the project in (prod only), as accessPolicies/<n>/servicePerimeters/<name>. null = no perimeter. | `string` | `null` | no |
| <a name="input_workloads_roles"></a> [workloads\_roles](#input\_workloads\_roles) | Roles of the stage 5 service account in this project. Only what the stage 5 components need. | `list(string)` | <pre>[<br/>  "roles/container.admin",<br/>  "roles/compute.instanceAdmin.v1",<br/>  "roles/compute.loadBalancerAdmin",<br/>  "roles/compute.securityAdmin",<br/>  "roles/cloudsql.admin",<br/>  "roles/storage.admin",<br/>  "roles/file.editor",<br/>  "roles/redis.admin",<br/>  "roles/backupdr.admin",<br/>  "roles/binaryauthorization.policyEditor",<br/>  "roles/iam.serviceAccountAdmin",<br/>  "roles/iam.serviceAccountUser",<br/>  "roles/resourcemanager.projectIamAdmin",<br/>  "roles/monitoring.editor"<br/>]</pre> | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_project_id"></a> [project\_id](#output\_project\_id) | ID of the project (with its random suffix). |
| <a name="output_project_number"></a> [project\_number](#output\_project\_number) | Number of the project. |
| <a name="output_service_agents"></a> [service\_agents](#output\_service\_agents) | Google service agents of the project (members, serviceAccount:...), by name. sql is null when Cloud SQL is off. |
<!-- END_TF_DOCS -->
