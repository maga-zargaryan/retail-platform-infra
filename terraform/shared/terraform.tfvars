aws_region = "eu-west-1"

services       = ["ui", "catalog", "cart", "orders", "checkout"]
images_to_keep = 20

# Environments are created for a test and destroyed straight after: shortest window.
kms_deletion_window_in_days = 7
