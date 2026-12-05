aws_region  = "eu-west-1"
environment = "dev"

vpc_cidr                 = "10.40.0.0/16"
availability_zones       = ["eu-west-1a", "eu-west-1b"]
public_subnet_cidrs      = ["10.40.1.0/24", "10.40.2.0/24"]
private_app_subnet_cidrs = ["10.40.11.0/24", "10.40.12.0/24"]
private_db_subnet_cidrs  = ["10.40.21.0/24", "10.40.22.0/24"]

# Everything Fargate tasks need without a NAT gateway: image pulls (ecr.*), logs,
# secrets, ECS Exec (ssm*), Service Connect (ecs*), order events (sqs).
interface_endpoints = ["ecr.api", "ecr.dkr", "logs", "secretsmanager", "ssm", "ssmmessages", "ecs", "ecs-agent", "ecs-telemetry", "sqs"]
# Non-production: endpoints in one AZ (reduced redundancy, reduced cost).
endpoint_az_count = 1

flow_log_retention_in_days  = 7
kms_deletion_window_in_days = 7

domain_name = "dev.shop.margarita.c-loud.am"
