output "vpc_id" {
  description = "Environment VPC."
  value       = module.environment.vpc_id
}

output "acm_certificate_arn" {
  description = "Validated certificate for the environment domain."
  value       = module.environment.acm_certificate_arn
}

output "ssm_parameter_names" {
  description = "Published contract parameters."
  value       = module.environment.ssm_parameter_names
}
