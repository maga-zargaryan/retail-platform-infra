output "repository_urls" {
  description = "Image repository URL per service."
  value       = { for svc, repo in aws_ecr_repository.this : svc => repo.repository_url }
}

output "kms_key_arn" {
  description = "Key encrypting the image repositories."
  value       = module.kms.arn
}

output "ssm_parameter_names" {
  description = "Published contract parameters."
  value       = [for p in aws_ssm_parameter.this : p.name]
}
