# Network reference

## Layout (per environment)

| Tier | dev | prod | Holds | Route to the internet |
|---|---|---|---|---|
| VPC | `10.40.0.0/16` | `10.50.0.0/16` | | |
| public | `10.40.1.0/24`, `10.40.2.0/24` | `10.50.1.0/24`, `10.50.2.0/24` | ALB only | Internet gateway |
| app | `10.40.11.0/24`, `10.40.12.0/24` | `10.50.11.0/24`, `10.50.12.0/24` | ECS tasks, interface endpoints | **none** |
| db | `10.40.21.0/24`, `10.40.22.0/24` | `10.50.21.0/24`, `10.50.22.0/24` | RDS, ElastiCache | **none** |

Two Availability Zones (`eu-west-1a`, `eu-west-1b`). Public subnets do not assign public
IPs automatically. The default security group is emptied.

## How private tasks reach AWS without a NAT gateway

```text
ECS task (app subnet)
  ├── ECR API / ECR registry  ─┐
  ├── CloudWatch Logs          │  interface endpoints (private DNS, HTTPS from the VPC CIDR)
  ├── Secrets Manager, SSM     │  dev: 1 AZ · prod: 2 AZ
  ├── ssmmessages (ECS Exec)   │
  ├── ECS, ECS agent/telemetry │  (Service Connect, task metadata)
  ├── SQS                     ─┘
  ├── S3 (image layers)       ── gateway endpoint (free, route tables of app + db subnets)
  └── DynamoDB (carts)        ── gateway endpoint (free)
```

Any new AWS API a service needs must get an endpoint here first; otherwise the call
times out (there is no other way out of the VPC).

## Flow logs

All traffic (accepted and rejected), 60-second aggregation, to
`/retail-store/flow-logs/<env>` encrypted with the environment key. Retention: 7 days
(dev), 365 days (prod).

## Keys

| Key alias | Used by |
|---|---|
| `alias/retail-shared` | ECR repositories |
| `alias/retail-<env>` | RDS, ElastiCache, DynamoDB, SQS, Secrets Manager, SNS (via those services only), CloudWatch Logs and alarms |

Rotation is enabled; keys are created only with the `Project=retail-store` tag, which is
what the CI roles' KMS permissions are conditioned on.

## Certificates and DNS

One ACM certificate per environment for its domain, validated with DNS records written into
the imported zone (zone ID read from `/retail-store/route53_zone_id`). retail-infra adds the
A alias record for the load balancer.
