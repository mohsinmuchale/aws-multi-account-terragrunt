data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "role_arns" {
  description = "Map of created IAM Role ARNs"
  value       = { for k, v in aws_iam_role.this : k => v.arn }
}

output "role_names" {
  description = "Map of created IAM Role names"
  value       = { for k, v in aws_iam_role.this : k => v.name }
}

output "customer_managed_policy_arns" {
  description = "Map of created Customer Managed Policy ARNs"
  value       = { for k, v in aws_iam_policy.custom : k => v.arn }
}

output "instance_profile_arns" {
  description = "Map of created Instance Profile ARNs"
  value       = { for k, v in aws_iam_instance_profile.this : k => v.arn }
}
