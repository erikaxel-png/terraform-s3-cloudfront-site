############################################
# Step 3 — Provider: tell Terraform "use AWS in this region"
############################################
# Terraform needs to know which cloud it should talk to, and where.
# We keep the region as a variable so you can change it without editing code.
provider "aws" {
  region = var.aws_region
}

############################################
# Step 4 — S3 static website (public)
############################################
# Goal: create a bucket that can serve a simple website (index.html, error.html)
# For this tutorial, we keep it public so CloudFront can fetch content from
# the S3 *website endpoint*. (We’ll learn the private/OAC pattern later.)

# 4.1) Create the S3 bucket (object storage)
# - Name must be globally unique across all AWS accounts.
# - force_destroy lets you 'terraform destroy' even if files are still inside
#   (useful while learning so you don’t get stuck).
resource "aws_s3_bucket" "site" {
  bucket        = var.bucket_name
  force_destroy = true
}

# 4.2) Adjust public-access settings so a *bucket policy* can make objects public.
# AWS blocks public access by default. For website hosting, we specifically say:
# - Keep ACLs blocked (we won’t use ACLs).
# - Allow a public *policy* (that’s how we grant anonymous read).
resource "aws_s3_bucket_public_access_block" "pab" {
  bucket                  = aws_s3_bucket.site.id
  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = false # allow a public bucket policy
  restrict_public_buckets = false # allow this bucket to be publicly readable
}

# 4.3) Turn on S3 website hosting and point to our two files.
# This enables the S3 *website endpoint* (an HTTP-only URL).
resource "aws_s3_bucket_website_configuration" "web" {
  bucket = aws_s3_bucket.site.id

  index_document { suffix = "index.html" }
  error_document { key = "error.html" }
}

# 4.4) Define a policy that allows anyone on the internet to GET objects.
# Static websites must be readable by anonymous users (browsers).
# This *does not* allow writes; it’s read-only.
data "aws_iam_policy_document" "public_read" {
  statement {
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.site.arn}/*"]
    principals {
      type        = "AWS"
      identifiers = ["*"]
    } # “*” = anyone
  }
}

# 4.5) Attach that policy to the bucket.
# We depend on the public-access settings being applied first, or AWS would reject it.
resource "aws_s3_bucket_policy" "public" {
  bucket     = aws_s3_bucket.site.id
  policy     = data.aws_iam_policy_document.public_read.json
  depends_on = [aws_s3_bucket_public_access_block.pab]
}

############################################
# Step 5 — CloudFront in front of the S3 website
############################################
# Big picture:
# - Users talk to CloudFront over HTTPS (fast, global POPs, TLS handled).
# - CloudFront fetches content from the S3 *website endpoint* (which is HTTP-only).
# - Minimal cache behavior: just serve GET/HEAD and redirect users to HTTPS.

resource "aws_cloudfront_distribution" "cdn" {
  # Turn it on, and serve "index.html" at the root path "/".
  enabled             = true
  default_root_object = "index.html"

  # 5.1) ORIGIN: where CloudFront fetches from.
  # We point at the S3 *website endpoint* created by Step 4.
  # Because it’s a generic HTTP origin, we use custom_origin_config.
  origin {
    origin_id   = "s3-website"
    domain_name = aws_s3_bucket_website_configuration.web.website_endpoint

    custom_origin_config {
      origin_protocol_policy = "http-only" # CloudFront -> S3 website uses HTTP
      http_port              = 80
      https_port             = 443         # required by the schema; unused here
      origin_ssl_protocols   = ["TLSv1.2"] # required by the schema; unused for http-only
    }
  }

  # 5.2) DEFAULT CACHE BEHAVIOR: how CloudFront serves/caches to users.
  # - Only allow basic web reads (GET/HEAD).
  # - Force end-users to HTTPS even though the origin is HTTP.
  default_cache_behavior {
    target_origin_id       = "s3-website"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]

    #Required in this minimal setup
    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

  }

  # Add required restrictions block (no geo restrictions)
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # 5.3) Certificate: use the free *.cloudfront.net TLS cert.
  # You’ll get a URL like d123abcd.cloudfront.net that works over HTTPS.
  viewer_certificate {
    cloudfront_default_certificate = true
  }
}
