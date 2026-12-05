module "kms" {
  source = "../kms-key"

  alias                   = "retail-shared"
  description             = "Retail Store container image encryption (ECR)"
  deletion_window_in_days = var.kms_deletion_window_in_days
  via_services            = ["ecr"]
}

# One repository per microservice. Tags are immutable so a released version can
# never be overwritten; force_delete lets destroy.yml remove them with their images.
resource "aws_ecr_repository" "this" {
  for_each = toset(var.services)

  name                 = "retail-store/${each.value}"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "KMS"
    kms_key         = module.kms.arn
  }
}

resource "aws_ecr_lifecycle_policy" "this" {
  for_each = aws_ecr_repository.this

  repository = each.value.name
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Remove untagged images (failed or superseded pushes)"
        selection = {
          tagStatus   = "untagged"
          countType   = "sinceImagePushed"
          countUnit   = "days"
          countNumber = 1
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep the most recent releases"
        selection = {
          tagStatus   = "any"
          countType   = "imageCountMoreThan"
          countNumber = var.images_to_keep
        }
        action = { type = "expire" }
      },
    ]
  })
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# Contract consumed by retail-app (release) and retail-infra (task definitions).
locals {
  parameters = merge(
    {
      ecr_registry = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${data.aws_region.current.region}.amazonaws.com"
      kms_key_arn  = module.kms.arn
    },
    { for svc, repo in aws_ecr_repository.this : "ecr/${svc}" => repo.repository_url },
  )
}

resource "aws_ssm_parameter" "this" {
  for_each = local.parameters

  name  = "/retail-store/shared/${each.key}"
  type  = "String"
  value = each.value
}
