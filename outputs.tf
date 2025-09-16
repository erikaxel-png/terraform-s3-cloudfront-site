############################################
# Step 7 — Outputs
############################################
# Outputs tell Terraform: “After I run apply, show me these values.”
# Why this matters:
# - Saves you from digging in the AWS Console.
# - Lets you quickly copy/paste important URLs.
# - In interviews, you can explain that outputs make infra easier to use.

# 7.1) CloudFront URL
# - AWS assigns your distribution a random domain like:
#   d1234abcd5678.cloudfront.net
# - This is the HTTPS URL where your site will be available.
output "cloudfront_url" {
  value       = aws_cloudfront_distribution.cdn.domain_name
  description = "Your website’s CloudFront URL (open this in a browser)."
}

# (Optional but handy while learning)
# Show the direct S3 website endpoint too.
# - This is the plain HTTP URL that S3 provides directly.
# - It helps you test before CloudFront finishes deploying.
output "s3_website_endpoint" {
  value       = aws_s3_bucket_website_configuration.web.website_endpoint
  description = "Direct S3 website endpoint (HTTP-only)."
}
