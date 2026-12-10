# Operations

## Deploy

| Stack | Directory | State key | Contains |
|---|---|---|---|
| shared | `terraform/shared` | `platform/shared` | ECR repositories, registry key |
| dev | `terraform/environments/dev` | `platform/dev` | VPC, endpoints, flow logs, key, certificate |
| prod | `terraform/environments/prod` | `platform/prod` | same, sized for production |

Merging a Terraform change to `main` (or Actions → Deploy → Run workflow) applies
shared → dev, then prod after approval when `PRODUCTION_ENABLED` is `true`.

Typical durations: shared ~1 min, dev ~8 min (endpoints and certificate validation).

## Destroy

Actions → Destroy → choose the stack and type its name again.

```text
retail-infra <env>  →  platform <env>  →  platform shared
```

Destroy the workload first: its load balancer, tasks and databases sit in this VPC and use
its keys. `shared` can go last at any time; images are deleted with the repositories.

## Changing things safely

| Change | Note |
|---|---|
| Add an interface endpoint | Add the service to `interface_endpoints` in the environment's tfvars |
| Add a microservice | Add it to `services` in `terraform/shared/terraform.tfvars` (new ECR repository and SSM parameter) |
| Change CIDRs or AZs | Replaces the VPC; destroy retail-infra for that environment first |
| Keep more releases | `images_to_keep` in shared tfvars (only tagged releases are counted) |

## Common problems

| Symptom | Fix |
|---|---|
| `ServiceLinkedRoleNotFoundFault` creating the ElastiCache subnet group | The role may create that service-linked role (bootstrap); re-run the deploy |
| Certificate validation waits a long time | Check the validation CNAME exists in the zone; DNS can take a few minutes |
| Destroy fails: VPC has dependencies | retail-infra for that environment is still deployed; destroy it first |
| retail-infra plan cannot read `/retail-store/<env>/…` | This stack is not deployed |
