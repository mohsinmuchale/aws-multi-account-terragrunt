output "instance_ids" {
  value = { for k, v in aws_instance.this : k => v.id }
}

output "private_ips" {
  value = { for k, v in aws_instance.this : k => v.private_ip }
}

output "security_group_ids" {
  value = { for k, v in aws_security_group.this : k => v.id }
}
data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}
