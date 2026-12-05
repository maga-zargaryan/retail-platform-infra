output "vpc_id" {
  description = "Environment VPC."
  value       = module.vpc.vpc_id
}

output "app_subnet_ids" {
  description = "Private subnets for ECS tasks."
  value       = module.vpc.private_subnets
}

output "kms_key_arn" {
  description = "Environment encryption key."
  value       = module.kms.arn
}

output "acm_certificate_arn" {
  description = "Validated certificate for the environment domain."
  value       = aws_acm_certificate_validation.this.certificate_arn
}

output "ssm_parameter_names" {
  description = "Published contract parameters."
  value       = [for p in aws_ssm_parameter.this : p.name]
}
