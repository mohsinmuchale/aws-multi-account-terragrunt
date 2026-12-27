data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "db_instance_id" {
  description = "RDS instance ID"
  value       = aws_db_instance.this.id
}

output "db_instance_arn" {
  description = "RDS instance ARN"
  value       = aws_db_instance.this.arn
}

output "db_instance_endpoint" {
  description = "RDS endpoint including port"
  value       = aws_db_instance.this.endpoint
}

output "db_instance_address" {
  description = "RDS hostname"
  value       = aws_db_instance.this.address
}

output "db_instance_port" {
  description = "RDS database port"
  value       = aws_db_instance.this.port
}

output "db_subnet_group_name" {
  description = "RDS DB subnet group name"
  value       = aws_db_subnet_group.this.name
}

output "security_group_id" {
  description = "RDS security group ID"
  value       = aws_security_group.rds.id
}

output "security_group_name" {
  description = "RDS security group name"
  value       = aws_security_group.rds.name
}

output "master_user_secret_arn" {
  description = "Secrets Manager ARN containing the RDS master credentials"

  value = try(
    aws_db_instance.this.master_user_secret[0].secret_arn,
    null
  )
}
