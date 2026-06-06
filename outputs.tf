output "bucket_ids" {
  description = "Map of bucket name to bucket ID"
  value = {
    for name, bucket in aws_s3_bucket.this :
    name => bucket.id
  }
}

output "bucket_arns" {
  description = "Map of bucket name to bucket ARN"
  value = {
    for name, bucket in aws_s3_bucket.this :
    name => bucket.arn
  }
}

output "bucket_domain_names" {
  description = "Map of bucket name to bucket domain name"
  value = {
    for name, bucket in aws_s3_bucket.this :
    name => bucket.bucket_domain_name
  }
}

output "bucket_regional_domain_names" {
  description = "Map of bucket name to bucket regional domain name"
  value = {
    for name, bucket in aws_s3_bucket.this :
    name => bucket.bucket_regional_domain_name
  }
}

output "bucket_regions" {
  description = "Map of bucket name to bucket region"
  value = {
    for name, bucket in aws_s3_bucket.this :
    name => bucket.region
  }
}

output "website_endpoints" {
  description = "Map of bucket name to website endpoint (if enabled)"
  value = {
    for name, config in aws_s3_bucket_website_configuration.this :
    name => config.website_endpoint
  }
}

output "website_domains" {
  description = "Map of bucket name to website domain (if enabled)"
  value = {
    for name, config in aws_s3_bucket_website_configuration.this :
    name => config.website_domain
  }
}