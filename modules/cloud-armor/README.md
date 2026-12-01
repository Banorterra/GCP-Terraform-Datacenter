# modules/cloud-armor

Cloud Armor security policy: the web application firewall (WAF) in front of the external load balancer
(`modules/load-balancer`). Attached to the load balancer's backend service, so it filters every request before it
reaches the VMs.

| Priority | Rule | Action |
|---|---|---|
| 1000 | `blocked_ip_ranges` (only if not empty) | 403 |
| 2000 + n | One rule per OWASP preconfigured expression in `owasp_rules` (SQL injection, XSS, LFI, RFI, RCE, scanners, ...) | 403 |
| 3000 | More than `rate_limit_per_minute` requests per minute from one IP | 429 |
| 2147483647 | Everything else | allow |

`waf_sensitivity` (1 to 4) sets how strict the OWASP rules are; 1 has the fewest false positives.

Cost: Cloud Armor Standard charges per policy and per rule (about 5 USD per policy and 1 USD per rule each month)
plus a small amount per million requests.

## Test

```
terraform test   # from modules/cloud-armor, mock provider, no credentials
```
