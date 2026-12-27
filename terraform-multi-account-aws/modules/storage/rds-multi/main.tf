data "aws_caller_identity" "current" {}

# ---------------------------------------------------------
# Flatten Ingress Rules
# ---------------------------------------------------------
locals {
  flat_ingress_rules = flatten([
    for db_key, db_config in var.databases : [
      for rule in db_config.ingress_rules : {
        db_key                   = db_key
        description              = rule.description
        from_port                = rule.from_port
        to_port                  = rule.to_port
        protocol                 = rule.protocol
        cidr_ipv4                = rule.cidr_ipv4
        source_security_group_id = rule.source_security_group_id
      }
    ]
  ])

  ingress_rules_map = {
    for rule in local.flat_ingress_rules : "${rule.db_key}-${rule.description}" => rule
  }
}

# ---------------------------------------------------------
# Security Groups & Rules (Per Database VPC)
# ---------------------------------------------------------
resource "aws_security_group" "rds" {
  for_each    = var.databases
  name        = each.value.security_group_name
  description = each.value.security_group_description
  vpc_id      = each.value.vpc_id

  tags = merge(
    var.tags,
    each.value.tags,
    { Name = each.value.security_group_name }
  )
}

resource "aws_vpc_security_group_ingress_rule" "rds" {
  for_each                     = local.ingress_rules_map
  security_group_id            = aws_security_group.rds[each.value.db_key].id
  description                  = each.value.description
  from_port                    = each.value.from_port
  to_port                      = each.value.to_port
  ip_protocol                  = each.value.protocol
  cidr_ipv4                    = each.value.cidr_ipv4
  referenced_security_group_id = each.value.source_security_group_id
}

resource "aws_vpc_security_group_egress_rule" "rds" {
  for_each          = var.databases
  security_group_id = aws_security_group.rds[each.key].id
  description       = "Allow outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# ---------------------------------------------------------
# Subnet Groups (Uses Specific Subnets Per Database)
# ---------------------------------------------------------
resource "aws_db_subnet_group" "this" {
  for_each    = var.databases
  name        = each.value.db_subnet_group_name
  description = "DB subnet group for ${each.value.identifier}"
  subnet_ids  = each.value.subnet_ids

  tags = merge(
    var.tags,
    each.value.tags,
    { Name = each.value.db_subnet_group_name }
  )
}

# ---------------------------------------------------------
# DB Parameter Group (Enables General and Slow Query Logging)
# ---------------------------------------------------------
resource "aws_db_parameter_group" "this" {
  for_each    = var.databases
  name        = "${each.value.identifier}-pg"
  family      = "mysql8.4"
  description = "Parameter group for ${each.value.identifier}"

  parameter {
    name  = "general_log"
    value = "1"
  }

  parameter {
    name  = "slow_query_log"
    value = "1"
  }

  tags = merge(var.tags, each.value.tags)

  lifecycle {
    create_before_destroy = true
  }
}

# ---------------------------------------------------------
# DB Option Group (MariaDB Audit Plugin for Audit Logs)
# ---------------------------------------------------------
resource "aws_db_option_group" "this" {
  for_each                 = var.databases
  name                     = "${each.value.identifier}-audit-og"
  engine_name              = "mysql"
  major_engine_version     = "8.4"
  option_group_description = "Option group for mysql with audit enabled."

  option {
    option_name = "MARIADB_AUDIT_PLUGIN"

    option_settings {
      name  = "SERVER_AUDIT_EVENTS"
      value = "CONNECT,QUERY"
    }
  }

  tags = merge(var.tags, each.value.tags)

  lifecycle {
    create_before_destroy = true
  }
}

# ---------------------------------------------------------
# KMS Grant for RDS Service-Linked Role (Cross-Account KMS)
# ---------------------------------------------------------
resource "aws_kms_grant" "rds" {
  for_each          = var.databases
  name              = "${each.value.identifier}-rds-kms-grant"
  key_id            = each.value.kms_key_arn
  grantee_principal = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/aws-service-role/rds.amazonaws.com/AWSServiceRoleForRDS"
  operations = [
    "Encrypt",
    "Decrypt",
    "ReEncryptFrom",
    "ReEncryptTo",
    "GenerateDataKey",
    "GenerateDataKeyWithoutPlaintext",
    "DescribeKey",
    "CreateGrant"
  ]
}

# ---------------------------------------------------------
# RDS Instance
# ---------------------------------------------------------
resource "aws_db_instance" "this" {
  for_each = var.databases

  identifier        = each.value.identifier
  apply_immediately = var.apply_immediately

  # Engine & Versions
  engine                          = coalesce(each.value.engine, "mysql")
  engine_version                  = coalesce(each.value.engine_version, "8.4.11")
  instance_class                  = each.value.instance_class
  storage_type                    = coalesce(each.value.storage_type, "gp3")
  multi_az                        = coalesce(each.value.multi_az, true)
  backup_retention_period         = coalesce(each.value.backup_retention_period, 7)
  deletion_protection             = coalesce(each.value.deletion_protection, false)
  enabled_cloudwatch_logs_exports = coalesce(each.value.enabled_cloudwatch_logs_exports, ["audit", "error", "general", "slowquery"])

  # Attach Parameter Group and Option Group
  parameter_group_name = aws_db_parameter_group.this[each.key].name
  option_group_name    = aws_db_option_group.this[each.key].name

  # Database Config
  db_name               = each.value.database_name
  port                  = each.value.port
  username              = each.value.master_username
  allocated_storage     = each.value.allocated_storage
  max_allocated_storage = each.value.max_allocated_storage

  # Networking & Security
  db_subnet_group_name   = aws_db_subnet_group.this[each.key].name
  vpc_security_group_ids = [aws_security_group.rds[each.key].id]
  publicly_accessible    = var.publicly_accessible

  # IAM authentication
  iam_database_authentication_enabled = try(each.value.iam_database_authentication_enabled, var.iam_database_authentication_enabled, false)

  # Encryption & KMS
  storage_encrypted             = var.storage_encrypted
  kms_key_id                    = each.value.kms_key_arn
  manage_master_user_password   = var.manage_master_user_password
  master_user_secret_kms_key_id = coalesce(each.value.master_user_secret_kms_key_id, each.value.kms_key_arn)

  backup_window       = var.backup_window
  maintenance_window  = var.maintenance_window
  skip_final_snapshot = var.skip_final_snapshot

  tags = merge(
    var.tags,
    each.value.tags
  )

  depends_on = [aws_kms_grant.rds]
}


# ---------------------------------------------------------
# Disable Password Rotation for RDS-Managed Secrets
# ---------------------------------------------------------
resource "aws_secretsmanager_secret_rotation" "this" {
  for_each = var.manage_master_user_password ? var.databases : {}

  secret_id        = aws_db_instance.this[each.key].master_user_secret[0].secret_arn
  rotation_enabled = false
}

