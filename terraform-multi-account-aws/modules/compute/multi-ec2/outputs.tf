output "instance_ids" {
  description = "Map of all created EC2 instance IDs."
  value       = { for k, v in aws_instance.this : k => v.id }
}

output "private_ips" {
  description = "Map of all created EC2 private IP addresses."
  value       = { for k, v in aws_instance.this : k => v.private_ip }
}

output "security_group_ids" {
  description = "Map of Security Group IDs created per instance group."
  value       = { for k, v in aws_security_group.this : k => v.id }
}

data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}
