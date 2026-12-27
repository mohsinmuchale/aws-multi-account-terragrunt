data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "db_instance_id" {
  value = { for k, v in aws_db_instance.this : k => v.id }
}
output "db_instance_arn" {
  value = { for k, v in aws_db_instance.this : k => v.arn }
}
output "db_instance_endpoint" {
  value = { for k, v in aws_db_instance.this : k => v.endpoint }
}
output "db_instance_address" {
  value = { for k, v in aws_db_instance.this : k => v.address }
}
output "db_instance_port" {
  value = { for k, v in aws_db_instance.this : k => v.port }
}
output "db_subnet_group_name" {
  value = { for k, v in aws_db_subnet_group.this : k => v.name }
}
output "security_group_id" {
  value = { for k, v in aws_security_group.rds : k => v.id }
}
output "master_user_secret_arn" {
  value = { for k, v in aws_db_instance.this : k => try(v.master_user_secret[0].secret_arn, null) }
}
