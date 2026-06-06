# Terraform AWS S3 Module

A generic Terraform module to create S3 buckets with various features.
Works for ANY project!

## Features

- Static website hosting
- Versioning
- Server-side encryption (AES256 or KMS)
- Public access blocking
- CORS configuration
- Lifecycle rules (transitions, expiration)
- Bucket policies
- CloudFront OAI integration
- Access logging
- Intelligent tiering
- Object ownership controls

## Usage

### Simple Private Bucket
```hcl
module "s3" {
  source  = "terraform-3am-apocalypse/s3/aws"
  version = "1.0.0"

  project_name = "my-project"
  environment  = "prod"

  s3_buckets = {
    "storage" = {
      versioning_enabled = true
      sse_algorithm      = "AES256"
    }
  }
}