variable "aws_region" {
  description = "AWS region."
  type        = string
}

variable "services" {
  description = "Microservices that get an image repository."
  type        = list(string)
}

variable "images_to_keep" {
  description = "Number of most recent images kept per repository."
  type        = number
}

variable "kms_deletion_window_in_days" {
  description = "KMS key deletion window."
  type        = number
}
