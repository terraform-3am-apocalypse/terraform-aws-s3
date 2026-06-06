terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.0"
    }
  }
}

# ================================================
# S3 BUCKETS
# Generic - creates whatever user defines
# Supports: static websites, private storage, logging, versioning, etc.
# ================================================

resource "aws_s3_bucket" "this" {
  for_each = var.s3_buckets

  bucket        = each.value.bucket_name != "" ? each.value.bucket_name : "${var.project_name}-${each.key}-${var.environment}"
  force_destroy = each.value.force_destroy

  tags = merge(
    {
      Name        = each.value.bucket_name != "" ? each.value.bucket_name : "${var.project_name}-${each.key}"
      Environment = var.environment
      ManagedBy   = "Terraform"
    },
    var.tags
  )
}

# ================================================
# VERSIONING
# ================================================

resource "aws_s3_bucket_versioning" "this" {
  for_each = {
    for name, bucket in var.s3_buckets :
    name => bucket if bucket.versioning_enabled
  }

  bucket = aws_s3_bucket.this[each.key].id

  versioning_configuration {
    status = "Enabled"
  }
}

# ================================================
# SERVER-SIDE ENCRYPTION
# ================================================

resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  for_each = var.s3_buckets

  bucket = aws_s3_bucket.this[each.key].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = each.value.sse_algorithm
      kms_master_key_id = each.value.sse_algorithm == "aws:kms" ? each.value.kms_key_id : null
    }
    bucket_key_enabled = each.value.sse_algorithm == "aws:kms" ? true : false
  }
}

# ================================================
# PUBLIC ACCESS BLOCK
# ================================================

resource "aws_s3_bucket_public_access_block" "this" {
  for_each = var.s3_buckets

  bucket = aws_s3_bucket.this[each.key].id

  block_public_acls       = each.value.block_public_acls
  block_public_policy     = each.value.block_public_policy
  ignore_public_acls      = each.value.ignore_public_acls
  restrict_public_buckets = each.value.restrict_public_buckets
}

# ================================================
# STATIC WEBSITE HOSTING
# ================================================

resource "aws_s3_bucket_website_configuration" "this" {
  for_each = {
    for name, bucket in var.s3_buckets :
    name => bucket if bucket.website_enabled
  }

  bucket = aws_s3_bucket.this[each.key].id

  index_document {
    suffix = each.value.index_document
  }

  error_document {
    key = each.value.error_document
  }
}

# ================================================
# CORS CONFIGURATION
# ================================================

resource "aws_s3_bucket_cors_configuration" "this" {
  for_each = {
    for name, bucket in var.s3_buckets :
    name => bucket if length(bucket.cors_rules) > 0
  }

  bucket = aws_s3_bucket.this[each.key].id

  dynamic "cors_rule" {
    for_each = each.value.cors_rules
    content {
      allowed_headers = cors_rule.value.allowed_headers
      allowed_methods = cors_rule.value.allowed_methods
      allowed_origins = cors_rule.value.allowed_origins
      expose_headers  = cors_rule.value.expose_headers
      max_age_seconds = cors_rule.value.max_age_seconds
    }
  }
}

# ================================================
# LIFECYCLE RULES
# ================================================

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  for_each = {
    for name, bucket in var.s3_buckets :
    name => bucket if length(bucket.lifecycle_rules) > 0
  }

  bucket = aws_s3_bucket.this[each.key].id

  dynamic "rule" {
    for_each = each.value.lifecycle_rules
    content {
      id     = rule.value.id
      status = rule.value.enabled ? "Enabled" : "Disabled"

      filter {
        prefix = rule.value.prefix
      }

      # Transitions
      dynamic "transition" {
        for_each = rule.value.transitions
        content {
          days          = transition.value.days
          storage_class = transition.value.storage_class
        }
      }

      # Expiration
      dynamic "expiration" {
        for_each = rule.value.expiration_days != null ? [1] : []
        content {
          days = rule.value.expiration_days
        }
      }

      # Non-current version expiration
      dynamic "noncurrent_version_expiration" {
        for_each = rule.value.noncurrent_version_expiration_days != null ? [1] : []
        content {
          noncurrent_days = rule.value.noncurrent_version_expiration_days
        }
      }
    }
  }
}

# ================================================
# BUCKET POLICY
# ================================================

data "aws_iam_policy_document" "cloudfront_oai" {
  for_each = {
    for name, bucket in var.s3_buckets :
    name => bucket if length(bucket.cloudfront_oai_iam_arns) > 0
  }

  statement {
    sid    = "AllowCloudFrontOAI"
    effect = "Allow"

    principals {
      type        = "AWS"
      identifiers = each.value.cloudfront_oai_iam_arns
    }

    actions = [
      "s3:GetObject"
    ]

    resources = [
      "${aws_s3_bucket.this[each.key].arn}/*"
    ]
  }
}

resource "aws_s3_bucket_policy" "this" {
  for_each = {
    for name, bucket in var.s3_buckets :
    name => bucket if bucket.bucket_policy != "" || length(bucket.cloudfront_oai_iam_arns) > 0
  }

  bucket = aws_s3_bucket.this[each.key].id

  policy = each.value.bucket_policy != "" ? each.value.bucket_policy : data.aws_iam_policy_document.cloudfront_oai[each.key].json
}

# ================================================
# LOGGING
# ================================================

resource "aws_s3_bucket_logging" "this" {
  for_each = {
    for name, bucket in var.s3_buckets :
    name => bucket if bucket.logging_enabled
  }

  bucket = aws_s3_bucket.this[each.key].id

  target_bucket = each.value.logging_target_bucket
  target_prefix = each.value.logging_target_prefix
}

# ================================================
# OBJECT OWNERSHIP
# ================================================

resource "aws_s3_bucket_ownership_controls" "this" {
  for_each = var.s3_buckets

  bucket = aws_s3_bucket.this[each.key].id

  rule {
    object_ownership = each.value.object_ownership
  }
}

# ================================================
# INTELLIGENT TIERING
# ================================================

resource "aws_s3_bucket_intelligent_tiering_configuration" "this" {
  for_each = {
    for name, bucket in var.s3_buckets :
    name => bucket if bucket.intelligent_tiering_enabled
  }

  bucket = aws_s3_bucket.this[each.key].id
  name   = "EntireBucket"

  tiering {
    access_tier = "ARCHIVE_ACCESS"
    days        = 90
  }

  tiering {
    access_tier = "DEEP_ARCHIVE_ACCESS"
    days        = 180
  }
}