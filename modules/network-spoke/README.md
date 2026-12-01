# Module: network-spoke

The network of one environment (dev, qa or prod) in the hub-and-spoke landing zone:

- a custom-mode VPC in the environment's `net-host` project, marked as **Shared VPC host** (stage 4 attaches the
  app projects as service projects);
- one subnet with **Private Google Access**, **flow logs at 50%** and optional secondary ranges (GKE pods/services);
- **Cloud Router + Cloud NAT**, because VMs have no external IPs (org policy);
- an **NCC VPC spoke** on the hub of `3-networks/shared`. With a STAR hub, pass the `edge` group in
  `ncc_spoke_group` so environments only reach the hub (and on-prem through it), never each other;
- **DNS**: a private zone for the environment, plus peering zones to the hub VPC for the names it resolves
  (`gcp.banorterra.internal.` and the on-prem domain it forwards over the HA VPN);
- **firewall**: allow inside the subnet, IAP SSH to VMs tagged `ssh`, ICMP/80/443 from on-prem to VMs tagged
  `allow-onprem`, load balancer health checks (`35.191.0.0/16`, `130.211.0.0/22`, for stage 5), and an explicit deny-all.
- **private services access** (`psa_cidr`): a reserved range and the peering to Google's services VPC, so Cloud SQL,
  Filestore and Memorystore get private IPs (stages 4 and 5; public IP is blocked by org policy).

AWS analogy: a VPC shared with RAM to the workload accounts, attached to a Transit Gateway, with a NAT gateway.

Example: [examples/basic](examples/basic). Tests: `terraform test` from this folder (mock provider).

Regenerate the tables below with `scripts/docs.sh` (terraform-docs, config in `.terraform-docs.yml`).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 6.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_google"></a> [google](#provider\_google) | ~> 6.0 |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [google_compute_firewall.allow_from_onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.allow_health_checks](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.allow_iap_ssh](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.allow_internal](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.deny_all](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_global_address.psa](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_global_address) | resource |
| [google_compute_instance.gate](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_instance) | resource |
| [google_compute_network.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_network) | resource |
| [google_compute_router.nat](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router) | resource |
| [google_compute_router_nat.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router_nat) | resource |
| [google_compute_shared_vpc_host_project.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_shared_vpc_host_project) | resource |
| [google_compute_subnetwork.primary](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_subnetwork) | resource |
| [google_dns_managed_zone.env](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_managed_zone) | resource |
| [google_dns_managed_zone.peering](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_managed_zone) | resource |
| [google_network_connectivity_spoke.this](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/network_connectivity_spoke) | resource |
| [google_service_networking_connection.psa](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/service_networking_connection) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_dns_zone"></a> [dns\_zone](#input\_dns\_zone) | Private zone of this environment, ending with a dot (e.g. dev.gcp.banorterra.internal.). | `string` | n/a | yes |
| <a name="input_env"></a> [env](#input\_env) | Environment: dev, qa or prod. Goes into every name. | `string` | n/a | yes |
| <a name="input_hub_network_id"></a> [hub\_network\_id](#input\_hub\_network\_id) | ID of the hub VPC, the target of the DNS peering zones. | `string` | n/a | yes |
| <a name="input_ncc_hub_id"></a> [ncc\_hub\_id](#input\_ncc\_hub\_id) | ID of the Network Connectivity Center hub (output ncc\_hub\_id of 3-networks/shared). | `string` | n/a | yes |
| <a name="input_prefix"></a> [prefix](#input\_prefix) | Company prefix used in names (bnt). | `string` | n/a | yes |
| <a name="input_project_id"></a> [project\_id](#input\_project\_id) | Network host project of the environment (stage 1 net\_host\_project\_ids), e.g. bnt-dev-net-host. | `string` | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | Region of the subnet, Cloud Router and Cloud NAT. | `string` | n/a | yes |
| <a name="input_subnet_cidr"></a> [subnet\_cidr](#input\_subnet\_cidr) | Primary range of the environment subnet (cidr\_plan.<env>.subnet\_cidr). | `string` | n/a | yes |
| <a name="input_enable_gate_vm"></a> [enable\_gate\_vm](#input\_enable\_gate\_vm) | Create the Sprint 4 gate VM: a small VM that, at boot, resolves gate\_target\_host over DNS, pings it and fetches http://<host>/, and prints GATE: lines. Turn on for the test or the demo only. | `bool` | `false` | no |
| <a name="input_flow_logs_sampling"></a> [flow\_logs\_sampling](#input\_flow\_logs\_sampling) | Fraction of VPC flow logs sampled (spec: 50%). | `number` | `0.5` | no |
| <a name="input_gate_target_host"></a> [gate\_target\_host](#input\_gate\_target\_host) | On-prem host the gate VM tests (e.g. host.banorterra.local). Required when enable\_gate\_vm is true. | `string` | `""` | no |
| <a name="input_gate_vm_machine_type"></a> [gate\_vm\_machine\_type](#input\_gate\_vm\_machine\_type) | Machine type of the gate VM. | `string` | `"e2-micro"` | no |
| <a name="input_health_check_ranges"></a> [health\_check\_ranges](#input\_health\_check\_ranges) | Google-fixed ranges of load balancer health checks and proxies, allowed in to every VM and GKE node (stage 5 load balancers). | `list(string)` | <pre>[<br/>  "35.191.0.0/16",<br/>  "130.211.0.0/22"<br/>]</pre> | no |
| <a name="input_iap_source_range"></a> [iap\_source\_range](#input\_iap\_source\_range) | IAP TCP forwarding range (Google-fixed), allowed to SSH into VMs tagged ssh. | `string` | `"35.235.240.0/20"` | no |
| <a name="input_labels"></a> [labels](#input\_labels) | Labels for the resources that support them (DNS zones, NCC spoke). | `map(string)` | `{}` | no |
| <a name="input_ncc_spoke_group"></a> [ncc\_spoke\_group](#input\_ncc\_spoke\_group) | NCC group of the spoke. With a STAR hub, set the hub's "edge" group so environments only reach the center<br/>(the hub VPC) and never each other. null = the hub's default group (MESH: spokes reach each other). | `string` | `null` | no |
| <a name="input_onprem_cidrs"></a> [onprem\_cidrs](#input\_onprem\_cidrs) | On-prem ranges allowed in to VMs tagged allow-onprem (ICMP, 80, 443). | `list(string)` | `[]` | no |
| <a name="input_peered_dns_zones"></a> [peered\_dns\_zones](#input\_peered\_dns\_zones) | Domains resolved by the hub VPC (its own zone and the on-prem forwarding zone), each ending with a dot. | `list(string)` | `[]` | no |
| <a name="input_psa_cidr"></a> [psa\_cidr](#input\_psa\_cidr) | Range reserved for private services access (Cloud SQL, Filestore, Memorystore with private IP, used by stages 4 and 5). Must sit inside the environment block and clear of the subnet and secondary ranges. null = no private services access. | `string` | `null` | no |
| <a name="input_secondary_ranges"></a> [secondary\_ranges](#input\_secondary\_ranges) | Secondary ranges of the subnet, by name (e.g. GKE pods and services for stage 5). Empty = none. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_dns_zone_name"></a> [dns\_zone\_name](#output\_dns\_zone\_name) | Name of the environment's private DNS zone. |
| <a name="output_gate_vm_name"></a> [gate\_vm\_name](#output\_gate\_vm\_name) | Name of the Sprint 4 gate VM (null when enable\_gate\_vm is false). |
| <a name="output_host_project_id"></a> [host\_project\_id](#output\_host\_project\_id) | Shared VPC host project of the environment. |
| <a name="output_ncc_spoke_id"></a> [ncc\_spoke\_id](#output\_ncc\_spoke\_id) | ID of the NCC spoke. |
| <a name="output_network_id"></a> [network\_id](#output\_network\_id) | ID of the spoke VPC. |
| <a name="output_network_name"></a> [network\_name](#output\_network\_name) | Name of the spoke VPC. |
| <a name="output_network_self_link"></a> [network\_self\_link](#output\_network\_self\_link) | Self link of the spoke VPC. |
| <a name="output_psa_range_name"></a> [psa\_range\_name](#output\_psa\_range\_name) | Name of the private services access range (null without psa\_cidr). Stage 5 passes it as allocated\_ip\_range to Cloud SQL. |
| <a name="output_secondary_range_names"></a> [secondary\_range\_names](#output\_secondary\_range\_names) | Names of the subnet's secondary ranges (GKE ip\_allocation\_policy in stage 5). |
| <a name="output_subnet_cidr"></a> [subnet\_cidr](#output\_subnet\_cidr) | Primary range of the environment subnet. |
| <a name="output_subnet_self_link"></a> [subnet\_self\_link](#output\_subnet\_self\_link) | Self link of the environment subnet (stage 4 grants compute.networkUser on it). |
<!-- END_TF_DOCS -->
