# Stage 3: envs/shared

Root compartido de la etapa 3. Crea el hub (VPC, HA VPN, NCC, DNS) y la simulación de on-premise
(una segunda VPC con una VM Linux, dentro del mismo proyecto `net-hub` para no gastar un lugar de
billing). Los roots por entorno (`envs/{dev,qa,prod}/`) se conectan a lo que
este root expone.

Corre como `sa-terraform-networks`, prefijo de state `3-networks/shared`. Lee stage 1 (project IDs)
y stage 2 (VPN PSK secret) vía `terraform_remote_state`.

## Costo

Este root es el **más caro de todo el landing zone** porque el HA VPN se cobra por hora, estés o no
mandando tráfico.

| Recurso | USD/mes aprox | Nota |
|---|---|---|
| HA VPN (4 túneles: 2 por lado) | **~$146** | $0.05/h/túnel × 4 × 730h. Es el 95% del costo |
| VM `onprem-sim` (`e2-micro` Querétaro) | ~$7 | Querétaro no tiene free-tier |
| Boot disk 10 GB pd-balanced | ~$1 | |
| Cloud NAT de on-prem (1 VM) | ~$1 | $0.0014/h por VM; solo para el `apt-get` del arranque |
| Cloud DNS (4 zonas) | ~$0.80 | $0.20/zona/mes |
| NCC: VPC spoke del hub + hybrid spoke de la VPN | ~$0 | Se cobra por GB; tráfico sandbox negligible |
| Flow logs 50% | ~$1 | Mínimo sin tráfico |
| Resto (VPC, subnets, router, IP interna, firewall) | $0 | Gratis |
| **Total** | **~$156/mes** | |

### Pausar cuando no se usa

Para ahorrar ~$155/mes entre sesiones de trabajo, se puede destruir **solo este root** (stage 0/1/2
y los spokes de otros entornos quedan intactos) y volverlo a aplicar cuando se necesite el VPN. El
re-apply tarda ~5 min.

```bash
cd stages/3-networks/envs/shared
terraform init -backend-config="bucket=$(cd ../../../0-bootstrap && terraform output -raw state_bucket)"
export GOOGLE_IMPERSONATE_SERVICE_ACCOUNT="$(
  cd ../../../0-bootstrap && terraform output -json stage_service_accounts | jq -r .networks
)"
terraform destroy -auto-approve
```

El script `scripts/pause-stage-3.sh` corre esto por ti.

Al volver, un `terraform apply` (o un push a `main` que toque el root) vuelve a levantar todo con
los mismos nombres, CIDRs y ASNs — pero **la IP de los túneles VPN cambia**, así que si el
cliente tiene reglas de firewall contra nuestras IPs públicas del VPN, hay que actualizarlas.

### Optimizaciones que **no** hice y por qué

| Opción | Ahorro | Por qué no |
|---|---|---|
| Classic VPN en vez de HA VPN | ~$110/mes | El reto exige HA VPN |
| onprem-sim en `us-central1` (free tier e2-micro) | ~$7/mes | Rompe `gcp.resourceLocations` |
| Un solo túnel por lado | ~$73/mes | No es HA; rompe el spec |

## Qué expone

Outputs que consumen los spokes (`envs/{dev,qa,prod}`):
- `ncc_hub_id` — hub al que se attachan como spokes.
- `hub_vpc_id`, `hub_vpc_name`, `hub_project_id`, `hub_subnet_self_link`.
- `hub_dns_zone_name`, `hub_dns_zone`, `onprem_dns_zone` — zonas a las que se hace DNS peering.
- `onprem_host_internal_ip` — IP interna de la VM para pruebas Sprint 4.
- `cidr_plan` — plan de IPs completo (hub + onprem + dev/qa/prod) para no re-declarar CIDRs.

## Cómo correrlo

### Pre-requisitos
- Stage 1 aplicado con las APIs de red en `net-hub` (compute, dns, networkconnectivity, servicenetworking) y `roles/compute.instanceAdmin.v1` para `sa-terraform-networks` en `net-hub` (PR #23).
- Stage 2 aplicado con el secret `vpn-psk-onprem` en Secret Manager.

### Vía pipeline (recomendado)
`pr.yml` corre `plan` en el PR; `apply.yml` corre `apply` al mergear a `main`.

### Local
```bash
cd stages/3-networks/envs/shared
terraform init -backend-config="bucket=$(cd ../../../0-bootstrap && terraform output -raw state_bucket)"
export GOOGLE_IMPERSONATE_SERVICE_ACCOUNT="$(
  cd ../../../0-bootstrap && terraform output -json stage_service_accounts | jq -r .networks
)"
terraform plan -out tfplan
terraform apply tfplan
```

### Validación sin credenciales
```bash
terraform fmt -check
terraform validate
terraform test   # usa mock_provider; no toca GCP
```

## Sprint 4 gate

Antes de arrancar Sprint 4, una VM en `prod` debe:
1. Hacer `ping -c3 $(terraform output -raw onprem_host_internal_ip)` → responde.
2. `dig host.banorterra.local` desde dentro de la VPC prod → resuelve a la IP interna del on-prem.
3. `curl http://host.banorterra.local/` → responde (python http.server del startup script).

Si los 3 funcionan, el HA VPN + BGP + DNS cross-forwarding está bien.

## Referencia generada

Las tablas de abajo las genera `scripts/docs.sh` (terraform-docs). No las edites a mano.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9 |
| <a name="requirement_google"></a> [google](#requirement\_google) | ~> 6.0 |
| <a name="requirement_google-beta"></a> [google-beta](#requirement\_google-beta) | ~> 6.0 |
| <a name="requirement_random"></a> [random](#requirement\_random) | ~> 3.7 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_google"></a> [google](#provider\_google) | 6.50.0 |
| <a name="provider_terraform"></a> [terraform](#provider\_terraform) | n/a |

## Modules

No modules.

## Resources

| Name | Type |
|------|------|
| [google_compute_address.onprem_host](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_address) | resource |
| [google_compute_firewall.hub_allow_from_onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.hub_allow_iap_ssh](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.hub_deny_all](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.onprem_allow_dns_from_gcp](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.onprem_allow_from_gcp](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.onprem_allow_iap_ssh](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_firewall.onprem_deny_all](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_firewall) | resource |
| [google_compute_ha_vpn_gateway.hub](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_ha_vpn_gateway) | resource |
| [google_compute_ha_vpn_gateway.onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_ha_vpn_gateway) | resource |
| [google_compute_instance.onprem_host](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_instance) | resource |
| [google_compute_network.hub](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_network) | resource |
| [google_compute_network.onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_network) | resource |
| [google_compute_router.hub](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router) | resource |
| [google_compute_router.onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router) | resource |
| [google_compute_router_interface.hub](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router_interface) | resource |
| [google_compute_router_interface.onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router_interface) | resource |
| [google_compute_router_nat.onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router_nat) | resource |
| [google_compute_router_peer.hub](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router_peer) | resource |
| [google_compute_router_peer.onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_router_peer) | resource |
| [google_compute_shared_vpc_host_project.hub](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_shared_vpc_host_project) | resource |
| [google_compute_subnetwork.hub_primary](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_subnetwork) | resource |
| [google_compute_subnetwork.onprem_primary](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_subnetwork) | resource |
| [google_compute_vpn_tunnel.hub](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_vpn_tunnel) | resource |
| [google_compute_vpn_tunnel.onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/compute_vpn_tunnel) | resource |
| [google_dns_managed_zone.hub_forward_onprem](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_managed_zone) | resource |
| [google_dns_managed_zone.hub_internal](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_managed_zone) | resource |
| [google_dns_managed_zone.onprem_authoritative](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_managed_zone) | resource |
| [google_dns_record_set.onprem_host](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/dns_record_set) | resource |
| [google_network_connectivity_group.edge](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/network_connectivity_group) | resource |
| [google_network_connectivity_hub.main](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/network_connectivity_hub) | resource |
| [google_network_connectivity_spoke.hub_self](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/network_connectivity_spoke) | resource |
| [google_network_connectivity_spoke.onprem_vpn](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/network_connectivity_spoke) | resource |
| [google_secret_manager_secret_version_access.vpn_psk](https://registry.terraform.io/providers/hashicorp/google/latest/docs/data-sources/secret_manager_secret_version_access) | data source |
| [terraform_remote_state.org](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/data-sources/remote_state) | data source |
| [terraform_remote_state.security](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/data-sources/remote_state) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_billing_account"></a> [billing\_account](#input\_billing\_account) | Billing account ID, format XXXXXX-XXXXXX-XXXXXX. | `string` | n/a | yes |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment: dev, qa or prod; use shared for single-instance stages (1-org, 2-security). | `string` | n/a | yes |
| <a name="input_org_id"></a> [org\_id](#input\_org\_id) | Numeric ID of the GCP organization. | `string` | n/a | yes |
| <a name="input_pipeline_sa_project_id"></a> [pipeline\_sa\_project\_id](#input\_pipeline\_sa\_project\_id) | Seed project of stage 0, home of the pipeline service accounts. | `string` | n/a | yes |
| <a name="input_state_bucket"></a> [state\_bucket](#input\_state\_bucket) | Terraform state bucket (output state\_bucket of 0-bootstrap), used by terraform\_remote\_state. | `string` | n/a | yes |
| <a name="input_cidr_plan"></a> [cidr\_plan](#input\_cidr\_plan) | IP ranges for the hub, on-prem simulation and the three spokes. Sandbox defaults do not overlap.<br/>Replace with the client's signed plan once it exists (spec: "el plan de IP firmado del cliente").<br/>Each entry gives the whole block (routing/BGP) and the primary subnet CIDR used by the VPC. | <pre>object({<br/>    hub = object({<br/>      block        = string<br/>      subnet_cidr  = string<br/>      router_asn   = number<br/>      vpn_bgp_peer = string # /30 link-local range for BGP (GCP side gets .1, onprem side .2)<br/>    })<br/>    onprem = object({<br/>      block        = string<br/>      subnet_cidr  = string<br/>      router_asn   = number<br/>      vpn_bgp_peer = string<br/>    })<br/>    dev  = object({ block = string, subnet_cidr = string })<br/>    qa   = object({ block = string, subnet_cidr = string })<br/>    prod = object({ block = string, subnet_cidr = string })<br/>  })</pre> | <pre>{<br/>  "dev": {<br/>    "block": "10.20.0.0/16",<br/>    "subnet_cidr": "10.20.0.0/24"<br/>  },<br/>  "hub": {<br/>    "block": "10.0.0.0/22",<br/>    "router_asn": 64512,<br/>    "subnet_cidr": "10.0.0.0/24",<br/>    "vpn_bgp_peer": "169.254.10.0/30"<br/>  },<br/>  "onprem": {<br/>    "block": "172.16.0.0/16",<br/>    "router_asn": 64513,<br/>    "subnet_cidr": "172.16.1.0/24",<br/>    "vpn_bgp_peer": "169.254.10.0/30"<br/>  },<br/>  "prod": {<br/>    "block": "10.10.0.0/16",<br/>    "subnet_cidr": "10.10.0.0/24"<br/>  },<br/>  "qa": {<br/>    "block": "10.30.0.0/16",<br/>    "subnet_cidr": "10.30.0.0/24"<br/>  }<br/>}</pre> | no |
| <a name="input_dr_region"></a> [dr\_region](#input\_dr\_region) | Disaster-recovery region. | `string` | `"us-south1"` | no |
| <a name="input_flow_logs_sampling"></a> [flow\_logs\_sampling](#input\_flow\_logs\_sampling) | Fraction of VPC flow logs sampled (spec: 50%). | `number` | `0.5` | no |
| <a name="input_hub_dns_zone"></a> [hub\_dns\_zone](#input\_hub\_dns\_zone) | Private DNS zone for GCP-internal names (served from the hub). Must end with a dot. | `string` | `"gcp.banorterra.internal."` | no |
| <a name="input_iap_source_range"></a> [iap\_source\_range](#input\_iap\_source\_range) | IAP TCP forwarding source range. Google-fixed. | `string` | `"35.235.240.0/20"` | no |
| <a name="input_labels"></a> [labels](#input\_labels) | Common labels. Values must be lowercase letters, digits, '\_' or '-' (GCP rule): ti-001, not TI-001. | `map(string)` | `{}` | no |
| <a name="input_onprem_dns_zone"></a> [onprem\_dns\_zone](#input\_onprem\_dns\_zone) | Private DNS zone that simulates the client's internal domain (served from the on-prem VPC). Must end with a dot. | `string` | `"banorterra.local."` | no |
| <a name="input_onprem_vm_machine_type"></a> [onprem\_vm\_machine\_type](#input\_onprem\_vm\_machine\_type) | Machine type for the simulated on-prem VM. e2-micro is the smallest option to keep cost near zero. | `string` | `"e2-micro"` | no |
| <a name="input_primary_region"></a> [primary\_region](#input\_primary\_region) | Primary region. | `string` | `"northamerica-south1"` | no |
| <a name="input_project_prefix"></a> [project\_prefix](#input\_project\_prefix) | Short company prefix used in project IDs. Must match stages 0-2. | `string` | `"bnt"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_cidr_plan"></a> [cidr\_plan](#output\_cidr\_plan) | IP plan (same shape as var.cidr\_plan). Re-exposed so spokes do not re-declare CIDRs. |
| <a name="output_hub_dns_zone"></a> [hub\_dns\_zone](#output\_hub\_dns\_zone) | Hub DNS domain (with trailing dot). |
| <a name="output_hub_dns_zone_name"></a> [hub\_dns\_zone\_name](#output\_hub\_dns\_zone\_name) | Hub DNS managed-zone short name. Spokes DNS-peer to this. |
| <a name="output_hub_project_id"></a> [hub\_project\_id](#output\_hub\_project\_id) | Project that hosts the hub VPC (net-hub). |
| <a name="output_hub_subnet_self_link"></a> [hub\_subnet\_self\_link](#output\_hub\_subnet\_self\_link) | Primary-region hub subnet self-link. |
| <a name="output_hub_vpc_id"></a> [hub\_vpc\_id](#output\_hub\_vpc\_id) | Hub VPC self-link. Spokes peer/NCC-attach to it. |
| <a name="output_hub_vpc_name"></a> [hub\_vpc\_name](#output\_hub\_vpc\_name) | Hub VPC name. |
| <a name="output_hub_vpn_tunnel_names"></a> [hub\_vpn\_tunnel\_names](#output\_hub\_vpn\_tunnel\_names) | Names of the two HA VPN tunnels on the hub side. Useful for Monitoring dashboards. |
| <a name="output_ncc_edge_group"></a> [ncc\_edge\_group](#output\_ncc\_edge\_group) | NCC group the environment spokes (dev, qa, prod) join: in STAR they only see the center (hub VPC and VPN). |
| <a name="output_ncc_hub_id"></a> [ncc\_hub\_id](#output\_ncc\_hub\_id) | Network Connectivity Center hub ID. Spokes attach to this. |
| <a name="output_onprem_dns_zone"></a> [onprem\_dns\_zone](#output\_onprem\_dns\_zone) | On-prem DNS domain (with trailing dot). Forwarded from the hub. |
| <a name="output_onprem_host_internal_ip"></a> [onprem\_host\_internal\_ip](#output\_onprem\_host\_internal\_ip) | Internal IP of the on-prem simulation VM. Spokes should ping/HTTP this to prove the HA VPN works. |
| <a name="output_onprem_project_id"></a> [onprem\_project\_id](#output\_onprem\_project\_id) | Project that hosts the simulated on-prem VPC. |
| <a name="output_onprem_vpc_id"></a> [onprem\_vpc\_id](#output\_onprem\_vpc\_id) | Simulated on-prem VPC self-link. |
| <a name="output_onprem_vpn_tunnel_names"></a> [onprem\_vpn\_tunnel\_names](#output\_onprem\_vpn\_tunnel\_names) | Names of the two HA VPN tunnels on the on-prem side. |
<!-- END_TF_DOCS -->
