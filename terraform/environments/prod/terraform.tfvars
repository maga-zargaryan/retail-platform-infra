aws_region  = "eu-west-1"
environment = "prod"

vpc_cidr                 = "10.50.0.0/16"
availability_zones       = ["eu-west-1a", "eu-west-1b"]
public_subnet_cidrs      = ["10.50.1.0/24", "10.50.2.0/24"]
private_app_subnet_cidrs = ["10.50.11.0/24", "10.50.12.0/24"]
private_db_subnet_cidrs  = ["10.50.21.0/24", "10.50.22.0/24"]

# Everything Fargate tasks need without a NAT gateway: image pulls (ecr.*), logs,
# secrets, ECS Exec (ssm*), Service Connect (ecs*), order events (sqs).
interface_endpoints = ["ecr.api", "ecr.dkr", "logs", "secretsmanager", "ssm", "ssmmessages", "ecs", "ecs-agent", "ecs-telemetry", "sqs"]
# Production: endpoints in every AZ so an AZ failure does not cut access to AWS services.
endpoint_az_count = 2

flow_log_retention_in_days  = 365
kms_deletion_window_in_days = 30

domain_name = "shop.margarita.c-loud.am"
