output "repository_urls" {
  description = "Image repository URL per service."
  value       = module.registry.repository_urls
}

output "ssm_parameter_names" {
  description = "Published contract parameters."
  value       = module.registry.ssm_parameter_names
}
