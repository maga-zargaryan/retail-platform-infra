# retail-platform-infra

> Part of **Retail Store** · [retail-app](https://github.com/maga-zargaryan/retail-app) (source) · [retail-bootstrap](https://github.com/maga-zargaryan/retail-bootstrap) → **retail-platform-infra** → [retail-infra](https://github.com/maga-zargaryan/retail-infra)
>
> See [retail-app](https://github.com/maga-zargaryan/retail-app) for how the layers fit together.

Networking, encryption, certificates and image repositories for Retail Store:
one VPC per environment (dev, prod) and the shared ECR repositories.

```text
terraform/
├── modules/
│   ├── environment/   # dev/prod VPC, endpoints, KMS key, ACM certificate, SSM contract
│   ├── registry/      # ECR repositories (one per microservice) + registry KMS key
│   └── kms-key/       # customer-managed key with service-scoped key policy
├── environments/
│   ├── dev/           # state platform/dev,  config terraform.tfvars
│   └── prod/          # state platform/prod, config terraform.tfvars
└── shared/            # state platform/shared, config terraform.tfvars
```

## How the projects link

Four repositories, applied in this order. Each one hands its outputs to the next through **SSM Parameter Store** (`/retail-store/...`), never through another repo's Terraform state. Images travel through **ECR**; the version that runs is chosen in retail-infra.

```mermaid
flowchart LR
  B["retail-bootstrap<br/>state bucket · CI roles · GitHub settings · DNS zone"]
  P["retail-platform-infra<br/>ECR · VPC · endpoints · KMS · certificate"]
  A["retail-app<br/>5 services · tests · scans · images"]
  I["retail-infra<br/>ECS · databases · queue · ALB · alarms"]
  B -- "SSM: zone, boundary<br/>OIDC roles" --> P
  B -- "OIDC release role" --> A
  P -- "SSM: VPC, subnets, KMS, cert" --> I
  P -- "ECR repositories" --> A
  A -- "image svc:X.Y.Z<br/>(tag svc/vX.Y.Z)" --> I
  style P stroke-width:4px
```

| Repository | Gives | Takes |
|---|---|---|
| [retail-bootstrap](https://github.com/maga-zargaryan/retail-bootstrap) | state bucket, CI roles (OIDC), GitHub environments, `/retail-store/route53_*` | nothing (applied by an admin, locally) |
| [retail-platform-infra](https://github.com/maga-zargaryan/retail-platform-infra) | ECR repos, `/retail-store/<env>/*` (VPC, subnets, KMS, certificate) | bootstrap roles and zone |
| [retail-app](https://github.com/maga-zargaryan/retail-app) | images `retail-store/<svc>:X.Y.Z` in ECR | ECR repos, release role |
| [retail-infra](https://github.com/maga-zargaryan/retail-infra) | the running shop at `dev.shop.margarita.c-loud.am` | everything above, and `service_versions` picks the images |

Full guide with every diagram: [retail-app/docs](https://github.com/maga-zargaryan/retail-app/tree/main/docs) · one-page [cheat sheet](https://github.com/maga-zargaryan/retail-app/blob/main/docs/cheatsheet.md).

## Documentation

| Document | Contents |
|---|---|
| [docs/network.md](docs/network.md) | Subnets, endpoints, flow logs, keys, certificates |
| [docs/operations.md](docs/operations.md) | Stacks, deploy, destroy order, safe changes, common problems |

Whole-project documentation: [retail-app/docs](https://github.com/maga-zargaryan/retail-app/tree/main/docs).

## Network

```text
                Internet
                   │
        ┌──────────▼───────────┐  public   10.x0.1-2.0/24   ALB only (from retail-infra)
        ├──────────────────────┤  app      10.x0.11-12.0/24 ECS Fargate tasks, interface endpoints
        ├──────────────────────┤  db       10.x0.21-22.0/24 RDS, ElastiCache
        └──────────────────────┘
   no NAT: AWS services through VPC endpoints
   gateway: s3, dynamodb (free)
   interface: ecr.api, ecr.dkr, logs, secretsmanager, ssm, ssmmessages,
              ecs, ecs-agent, ecs-telemetry, sqs
```

## Design

| Decision | Why |
|---|---|
| No NAT gateway | Private subnets have no route to the internet; tasks reach AWS only through endpoints |
| Interface endpoints in 1 AZ (dev), 2 AZ (prod) | Endpoints are the main fixed cost; dev trades redundancy for cost |
| One KMS key per environment, one for the registry | Blast radius per environment; keys usable only through the listed AWS services |
| ECR tags immutable, scan on push, `force_delete` | A release can never be overwritten; destroy removes repositories with their images |
| Flow logs (ALL, 60 s) to a KMS-encrypted log group | Network audit trail; 7 days in dev, 365 in prod |
| Certificate validated through the imported zone | The zone ID comes from bootstrap's SSM contract, never from a lookup by name |
| Short KMS deletion window in dev | Environments are tested and destroyed straight after |

## Contract

Read from bootstrap: `/retail-store/route53_zone_id`, `/retail-store/boundary_arn`.

Published for retail-app and retail-infra:

| Parameter | Value |
|---|---|
| `/retail-store/shared/ecr_registry` | `<account>.dkr.ecr.<region>.amazonaws.com` |
| `/retail-store/shared/ecr/<service>` | Repository URL per microservice |
| `/retail-store/shared/kms_key_arn` | Registry key |
| `/retail-store/<env>/vpc_id`, `vpc_cidr` | Environment VPC |
| `/retail-store/<env>/public_subnet_ids`, `app_subnet_ids` | `StringList`, comma-joined |
| `/retail-store/<env>/db_subnet_group_name`, `cache_subnet_group_name` | RDS / ElastiCache subnet groups |
| `/retail-store/<env>/endpoint_sg_id` | Security group of the interface endpoints |
| `/retail-store/<env>/s3_prefix_list_id`, `dynamodb_prefix_list_id` | Gateway endpoint prefix lists (task egress rules) |
| `/retail-store/<env>/kms_key_arn` | Environment key |
| `/retail-store/<env>/acm_certificate_arn`, `domain_name`, `route53_zone_id` | Edge |

## Workflows

| Workflow | Trigger | What it does |
|---|---|---|
| `pr.yml` | pull request to `main` | fmt, validate, tflint, Trivy; read-only plan per stack (prod only when `PRODUCTION_ENABLED`); single required check `ci` |
| `deploy.yml` | push to `main` (terraform changes), manual | apply shared → dev → prod plan stored in S3 → approval → apply that exact plan |
| `destroy.yml` | manual, type the stack name to confirm | destroy one stack; destroy retail-infra for that environment first |

Every job assumes its own role through GitHub OIDC (see retail-bootstrap).
