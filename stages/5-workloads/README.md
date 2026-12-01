# Stage 5: workloads

Workloads que corren código para cada aplicación de cada entorno. Un root por `envs/{dev,qa,prod}/`,
prefijo de state `5-workloads/<env>`, corre como `sa-terraform-workloads`.

Los 3 roots usan el mismo `main.tf` que invoca `modules/app-workloads` por app. Las diferencias por
entorno viven en `terraform.auto.tfvars` (toggles y tamaños), no en el código.

## Qué crea (este PR)

Para cada entrada de `var.apps`:

| Pieza | Siempre | Toggle | Prod | QA | Dev |
|---|---|---|---|---|---|
| MIG regional + autoscaler + health check | ✓ | — | 2-4 `e2-small` | 1-2 `e2-small` | 1 `e2-micro` |
| Cloud Storage con CMEK + versioning + lifecycle | ✓ | `storage_buckets` | `data` + `backups` | `data` | `data` |
| GKE privado + node pool | | `enable_gke` | regional HA | zonal | — |
| Cloud SQL Postgres private IP + CMEK | | `enable_cloud_sql` | HA + replica DR | single-zone | — |
| Memorystore for Redis, IP privada (PSA) | | `enable_redis` | STANDARD_HA | BASIC | — |
| Load balancer externo HTTP(S) + Cloud Armor | | `enable_lb` | ✓ | ✓ | ✓ |

El load balancer es la única entrada pública: las VMs del MIG no tienen IP externa. Cada petición pasa por la
política de Cloud Armor (`modules/cloud-armor`: reglas OWASP de SQL injection, XSS, LFI, RFI, RCE y escáneres que
responden 403, y un límite de 300 peticiones por minuto por IP que responde 429) antes de llegar al MIG. Sin
dominio escucha HTTP en el puerto 80 de su IP; con `lb_domains` agrega HTTPS con certificado administrado por
Google y el 80 redirige a HTTPS.

Para probarlo después del apply (output `lb_urls`; el LB tarda unos minutos en propagarse):

```bash
curl -i http://<ip>/                       # 200: responde una VM del MIG
curl -i "http://<ip>/?id=1'%20OR%20'1'='1"   # 403: Cloud Armor bloquea la SQL injection
```

El spec también pide **ILB, Filestore y Backup-DR**: no están todavía (follow-ups).

## Decisiones

| Tema | Decisión | Por qué |
|---|---|---|
| Módulo umbrella | Un `modules/app-workloads` con toggles | Evita duplicar config entre envs; mismo patrón que `modules/app-project` |
| Recursos nativos (no CFT wrapper) | `google_container_cluster`, `google_sql_database_instance`, etc. directos | Control fino para sandbox económico; los wrappers CFT agregan mucho por default |
| GKE regional solo en prod | HA cuesta ~3× | Spec: HA solo en prod |
| Cloud SQL `password` via data source `google_secret_manager_secret_version_access` (solo pide `versions.access`, que da `secretAccessor`) | En vez de `password_wo` + ephemeral | El provider `google ~> 6.0` aún no expone `google_secret_manager_secret_version` como ephemeral resource; cuando lo haga, swap trivial (comentado en `cloud_sql.tf`). Mientras tanto el password queda en state cifrado |
| Dataplane V2 (eBPF) en GKE | `ADVANCED_DATAPATH` | NetworkPolicy + mejor observabilidad |
| Binary Authorization | `PROJECT_SINGLETON_POLICY_ENFORCE` | Spec: GKE con Binary Auth |
| Shielded VM en MIG y GKE | secure_boot + vTPM + integrity | Org policy `compute.requireShieldedVm` + spec |
| Sin IPs externas | Ninguna VM/clúster expone external IP | Org policy `compute.vmExternalIpAccess` |

## Costo (aprox, mensual por env)

| Env | Componentes | USD/mes aprox |
|---|---|---|
| dev | 1 `e2-micro` MIG + 1 bucket | ~$7 |
| qa | 1-2 `e2-small` MIG + GKE zonal 1-2 nodes + Cloud SQL `f1-micro` + 1 bucket | ~$200 |
| prod | 2-4 `e2-small` MIG + GKE regional 1-3 nodes + Cloud SQL HA `db-custom-2-7680` + replica DR + 2 buckets | ~$500 |

Total aproximado con los 3 envs encendidos: **~$700/mes**. Para parar entre sesiones, usar el
workflow `destroy.yml`. Los 3 envs se destruyen independientemente.

## Sprint 4 gate

Después de aplicar prod, desde una VM del MIG prod (vía IAP SSH):
```bash
gcloud compute ssh <mig-vm> --project=<prod-app-project> --tunnel-through-iap -- \
  "ping -c3 <onprem-host-ip> && dig +short host.banorterra.local && curl -s http://host.banorterra.local/"
```
Los 3 (ping, dig, curl) deben responder para dar Sprint 4 por pasado.

## Cómo correrlo

Pre-requisitos: stages 0-4 aplicados para ese env (stage 4 crea los app projects; stage 3 spoke crea
el subnet; stage 2 tiene las CMEK keys y el secret `sql-admin-pass`).

Vía pipeline: PR a main dispara `pr.yml` (plan con plan-SA); merge dispara `apply.yml` con
`sa-terraform-workloads`.

Local, impersonando la SA:
```bash
cd stages/5-workloads/envs/prod
terraform init -backend-config="bucket=$(cd ../../../0-bootstrap && terraform output -raw state_bucket)"
export GOOGLE_IMPERSONATE_SERVICE_ACCOUNT="$(
  cd ../../../0-bootstrap && terraform output -json stage_service_accounts | jq -r .workloads
)"
terraform plan -out tfplan
terraform apply tfplan
```

Sin credenciales:
```bash
terraform fmt -check
terraform validate
terraform test     # mock_provider, no toca GCP
```

## Pendientes conocidos

- **Internal Load Balancer** para servicios GKE internos — PR aparte.
- **Filestore** — PR aparte.
- **CMEK en Memorystore**: requiere dar la llave al agente de Redis en la etapa 4.
- **Backup and DR Service** — el provider soporta parcial (unos recursos en beta). PR aparte con investigación.
- **Cloud SQL password_wo + ephemeral**: cuando el provider lo exponga, cambiar `data` → `ephemeral` en `modules/app-workloads/cloud_sql.tf`.
- **Apagar dev/qa fuera de horario** — spec lo pide. Candidate: GitHub Actions scheduled que dispare `destroy.yml` nocturno.
- **DR drill**: restaurar Cloud SQL y una carga de GKE en us-south1 dentro del RTO de 4h — manual, no hay test automatizado todavía.
