data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "key_arns" {
  description = "ARNs of the created KMS keys"
  value       = { for k, v in aws_kms_key.this : k => v.arn }
}

output "key_ids" {
  description = "IDs of the created KMS keys"
  value       = { for k, v in aws_kms_key.this : k => v.key_id }
}
