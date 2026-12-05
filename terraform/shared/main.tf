module "registry" {
  source = "../modules/registry"

  services                    = var.services
  images_to_keep              = var.images_to_keep
  kms_deletion_window_in_days = var.kms_deletion_window_in_days
}
