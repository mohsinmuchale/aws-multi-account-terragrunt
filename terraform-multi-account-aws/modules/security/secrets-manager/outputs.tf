data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "secret_arns" {
  description = "Map of created Secret ARNs"
  value       = { for k, v in aws_secretsmanager_secret.this : k => v.arn }
}

output "secret_ids" {
  description = "Map of created Secret IDs"
  value       = { for k, v in aws_secretsmanager_secret.this : k => v.id }
}
