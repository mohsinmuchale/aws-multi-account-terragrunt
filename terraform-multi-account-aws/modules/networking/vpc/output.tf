data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "vpc_id" {
  description = "VPC ID"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "VPC CIDR block"
  value       = aws_vpc.main.cidr_block
}

output "availability_zones" {
  description = "Availability zones used by the VPC"
  value       = local.selected_azs
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "public_subnet_cidrs" {
  description = "Public subnet CIDRs"
  value       = aws_subnet.public[*].cidr_block
}

output "private_app_subnet_ids" {
  description = "Private application subnet IDs"
  value       = aws_subnet.private_app[*].id
}

output "private_app_subnet_cidrs" {
  description = "Private application subnet CIDRs"
  value       = aws_subnet.private_app[*].cidr_block
}

output "private_db_subnet_ids" {
  description = "Private database subnet IDs"
  value       = aws_subnet.private_db[*].id
}

output "private_db_subnet_cidrs" {
  description = "Private database subnet CIDRs"
  value       = aws_subnet.private_db[*].cidr_block
}

output "public_route_table_id" {
  description = "Public route table ID"
  value       = try(aws_route_table.public[0].id, null)
}

output "private_app_route_table_id" {
  description = "Private application route table ID"
  value       = try(aws_route_table.private_app[0].id, null)
}
output "private_app_route_table_ids" {
  description = "List of all Private application route table IDs"
  value       = aws_route_table.private_app[*].id
}

output "private_db_route_table_id" {
  description = "Private database route table ID"
  value       = try(aws_route_table.private_db[0].id, null)
}

# =========================================================
# NAT
# =========================================================

output "nat_gateway_ids" {
  description = "NAT Gateway IDs"
  value       = aws_nat_gateway.nat_gw[*].id
}

output "nat_public_ips" {
  description = "Public Elastic IP addresses used by NAT Gateway"
  value       = aws_eip.nat_eip[*].public_ip
}

# =========================================================
# VPC Endpoint
# =========================================================

output "vpc_endpoint_security_group_id" {
  description = "VPC endpoint security group ID"
  value       = try(aws_security_group.vpc_endpoint_sg[0].id, null)
}

output "s3_vpc_endpoint_id" {
  description = "S3 VPC endpoint ID"
  value       = try(aws_vpc_endpoint.s3[0].id, null)
}

output "ssm_vpc_endpoint_id" {
  description = "SSM VPC endpoint ID"
  value       = try(aws_vpc_endpoint.ssm[0].id, null)
}

output "ecr_api_vpc_endpoint_id" {
  description = "ECR API VPC endpoint ID"
  value       = try(aws_vpc_endpoint.ecr_api[0].id, null)
}

output "dynamodb_vpc_endpoint_id" {
  description = "DynamoDB VPC endpoint ID"
  value       = try(aws_vpc_endpoint.dynamodb[0].id, null)
}

output "ecr_dkr_vpc_endpoint_id" {
  description = "ECR DKR VPC endpoint ID"
  value       = try(aws_vpc_endpoint.ecr_dkr[0].id, null)
}

output "logs_vpc_endpoint_id" {
  description = "CloudWatch Logs VPC endpoint ID"
  value       = try(aws_vpc_endpoint.logs[0].id, null)
}

output "kms_vpc_endpoint_id" {
  description = "KMS VPC endpoint ID"
  value       = try(aws_vpc_endpoint.kms[0].id, null)
}

output "ssmmessages_vpc_endpoint_id" {
  description = "SSM Messages VPC endpoint ID"
  value       = try(aws_vpc_endpoint.ssmmessages[0].id, null)
}

output "ec2messages_vpc_endpoint_id" {
  description = "EC2 Messages VPC endpoint ID"
  value       = try(aws_vpc_endpoint.ec2messages[0].id, null)
}

output "secretsmanager_vpc_endpoint_id" {
  description = "Secrets Manager VPC endpoint ID"
  value       = try(aws_vpc_endpoint.secretsmanager[0].id, null)
}

output "private_db_route_table_ids" {
  description = "List of all Private database route table IDs"
  value       = aws_route_table.private_db[*].id
}
