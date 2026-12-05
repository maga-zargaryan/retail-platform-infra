variable "services" {
  description = "Microservices that get an image repository (retail-store/<service>)."
  type        = list(string)

  validation {
    condition     = alltrue([for s in var.services : can(regex("^[a-z][a-z0-9-]*$", s))])
    error_message = "Service names must be lowercase letters, digits and hyphens."
  }
}

variable "images_to_keep" {
  description = "Number of most recent images kept per repository."
  type        = number
}

variable "kms_deletion_window_in_days" {
  description = "Waiting period before the registry KMS key is deleted."
  type        = number
}
