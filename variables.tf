############################################
# Step 6: Define input variables
############################################
# Variables let you parameterize your Terraform code.
# Instead of hardcoding values in main.tf, you define them here,
# and then supply them at runtime (or rely on defaults).
#
# Why? Reusability. You can spin up the same infra in
# different regions, or with different bucket names, without
# editing main.tf directly.

# 1) AWS region
# - Default = "us-east-1" (Virginia), which is AWS’s default and
#   the only region that works with some services (like CloudFront SSL certs).
# - You can override this when you apply, e.g.:
#     terraform apply -var="aws_region=eu-north-1"
#   if you want Stockholm instead.
variable "aws_region" {
  description = "AWS region where resources will be created"
  type        = string
  default     = "us-east-1"
}

# 2) Bucket name
# - Must be globally unique (DNS-safe, lowercase, no spaces).
# - Example: "erikaxel-terraform-demo-site"
# - No default here: you *must* supply it at apply time,
#   which ensures you think about uniqueness.
variable "bucket_name" {
  description = "Unique bucket name for the S3 website"
  type        = string
}
