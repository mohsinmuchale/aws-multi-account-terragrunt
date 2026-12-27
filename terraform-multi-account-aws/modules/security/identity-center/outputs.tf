output "user_ids" {
  description = "Map of user names to their Identity Store User IDs"
  value       = { for k, v in aws_identitystore_user.this : k => v.user_id }
}

output "group_ids" {
  description = "Map of group names to their Identity Store Group IDs"
  value       = { for k, v in aws_identitystore_group.this : k => v.group_id }
}

data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}
