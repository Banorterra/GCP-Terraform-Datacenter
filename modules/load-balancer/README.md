# modules/load-balancer

Global external Application Load Balancer (`EXTERNAL_MANAGED`) in front of one or more instance groups.

```
client -> global IP -> forwarding rule :80 / :443 -> target HTTP(S) proxy -> URL map
       -> backend service (Cloud Armor, health check, logs) -> instance group (MIG) :http
```

- **HTTP only** (default, `domains = []`): port 80 serves the application. Enough to test without a domain.
- **HTTPS** (`domains = ["app.example.com"]`): adds a Google-managed certificate, port 443, and port 80 redirects
  to HTTPS. The certificate stays `PROVISIONING` until the domain's A record points to `ip_address`.
- `security_policy` attaches a Cloud Armor policy (`modules/cloud-armor`) to the backend service.

The VMs need no public IP: the load balancer's proxies reach them from `35.191.0.0/16` and `130.211.0.0/22`,
which the stage 3 spoke firewall allows (`allow_health_checks`).

Cost: about 18 USD per month per forwarding rule plus traffic.

## Test

```
terraform test   # from modules/load-balancer, mock provider, no credentials
```
