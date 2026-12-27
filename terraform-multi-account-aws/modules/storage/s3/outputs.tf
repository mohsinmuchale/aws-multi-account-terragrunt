data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "bucket_ids" {
  description = "Map of bucket IDs (names)"
  value       = { for k, v in aws_s3_bucket.this : k => v.id }
}

output "bucket_arns" {
  description = "Map of bucket ARNs"
  value       = { for k, v in aws_s3_bucket.this : k => v.arn }
}

output "bucket_regional_domain_names" {
  description = "Map of bucket regional domain names"
  value       = { for k, v in aws_s3_bucket.this : k => v.bucket_regional_domain_name }
}
