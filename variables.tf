variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

# ================================================
# GENERIC S3 BUCKET DEFINITION
# User defines their own buckets
# Works for ANY project!
# ================================================

variable "s3_buckets" {
  description = "Map of S3 buckets to create"
  type = map(object({
    # Basic settings
    bucket_name = optional(string, "")  # If empty, auto-generated
    force_destroy = optional(bool, false)

    # Versioning
    versioning_enabled = optional(bool, false)

    # Server-side encryption
    sse_algorithm = optional(string, "AES256")  # AES256 or aws:kms
    kms_key_id    = optional(string, "")

    # Public access block
    block_public_acls       = optional(bool, true)
    block_public_policy     = optional(bool, true)
    ignore_public_acls      = optional(bool, true)
    restrict_public_buckets = optional(bool, true)

    # Static website hosting
    website_enabled = optional(bool, false)
    index_document  = optional(string, "index.html")
    error_document  = optional(string, "error.html")

    # CORS
    cors_rules = optional(list(object({
      allowed_headers = optional(list(string), [])
      allowed_methods = list(string)
      allowed_origins = list(string)
      expose_headers  = optional(list(string), [])
      max_age_seconds = optional(number, 3000)
    })), [])

    # Lifecycle rules
    lifecycle_rules = optional(list(object({
      id      = string
      enabled = optional(bool, true)
      prefix  = optional(string, "")

      # Transition to different storage classes
      transitions = optional(list(object({
        days          = number
        storage_class = string  # STANDARD_IA, INTELLIGENT_TIERING, GLACIER, DEEP_ARCHIVE
      })), [])

      # Expiration
      expiration_days = optional(number, null)

      # Non-current version expiration (for versioned buckets)
      noncurrent_version_expiration_days = optional(number, null)
    })), [])

    # Bucket policy
    bucket_policy = optional(string, "")

    # Allow CloudFront OAI access (for static websites)
    cloudfront_oai_iam_arns = optional(list(string), [])

    # Logging
    logging_enabled       = optional(bool, false)
    logging_target_bucket = optional(string, "")
    logging_target_prefix = optional(string, "")

    # Object ownership
    object_ownership = optional(string, "BucketOwnerEnforced")  # BucketOwnerEnforced, BucketOwnerPreferred, ObjectWriter

    # Intelligent tiering
    intelligent_tiering_enabled = optional(bool, false)
  }))
}

variable "tags" {
  description = "Additional tags for all resources"
  type        = map(string)
  default     = {}
}