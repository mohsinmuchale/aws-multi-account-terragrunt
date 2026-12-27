# ---------------------------------------------------------
# RDS Security Group
# ---------------------------------------------------------

resource "aws_security_group" "rds" {
  name        = var.security_group_name
  description = var.security_group_description
  vpc_id      = var.vpc_id

  tags = merge(
    var.tags,
    {
      Name = var.security_group_name
    }
  )
}


# ---------------------------------------------------------
# RDS Security Group Ingress
# ---------------------------------------------------------

resource "aws_vpc_security_group_ingress_rule" "rds" {
  for_each = {
    for rule in var.ingress_rules : rule.description => rule
  }

  security_group_id = aws_security_group.rds.id

  description = each.value.description

  from_port   = each.value.from_port
  to_port     = each.value.to_port
  ip_protocol = each.value.protocol

  cidr_ipv4                 = each.value.cidr_ipv4
  referenced_security_group_id = each.value.source_security_group_id
}


# ---------------------------------------------------------
# RDS Security Group Egress
# ---------------------------------------------------------

resource "aws_vpc_security_group_egress_rule" "rds" {
  security_group_id = aws_security_group.rds.id

  description = "Allow outbound traffic"

  ip_protocol = "-1"
  cidr_ipv4   = "0.0.0.0/0"
}


# ---------------------------------------------------------
# DB Subnet Group
# ---------------------------------------------------------

resource "aws_db_subnet_group" "this" {
  name        = var.db_subnet_group_name
  description = "DB subnet group for ${var.identifier}"

  subnet_ids = var.subnet_ids

  tags = merge(
    var.tags,
    {
      Name = var.db_subnet_group_name
    }
  )
}


# =========================================================
# RDS KMS GRANT
# =========================================================
# IMPORTANT:
# This resource MUST be outside aws_db_instance.this
# =========================================================

# =========================================================
# RDS KMS GRANT
# =========================================================
#resource "aws_kms_grant" "rds" {
#  name   = "${var.identifier}-rds-kms-grant"
#  key_id = var.kms_key_id
#
#  # Grant access to the RDS Service Principal instead of the SLR
#  grantee_principal = "arn:aws:iam::044909224738:role/aws-service-role/rds.amazonaws.com/AWSServiceRoleForRDS"
#
#  operations = [
#    "Encrypt",
#    "Decrypt",
#    "ReEncryptFrom",
#    "ReEncryptTo",
#    "GenerateDataKey",
#    "GenerateDataKeyWithoutPlaintext",
#    "DescribeKey",
#    "CreateGrant"
#  ]
#}

# ---------------------------------------------------------
# RDS Instance
# ---------------------------------------------------------

resource "aws_kms_grant" "rds" {
  name   = "${var.identifier}-rds-kms-grant"
  key_id = var.kms_key_id

  # Use the fully qualified ARN for the Service-Linked Role
  grantee_principal = "arn:aws:iam::044909224738:role/aws-service-role/rds.amazonaws.com/AWSServiceRoleForRDS"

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


resource "aws_db_instance" "this" {

  identifier = var.identifier

  # -------------------------------------------------------
  # Engine
  # -------------------------------------------------------

  engine         = var.engine
  engine_version = var.engine_version
  instance_class = var.instance_class


  # -------------------------------------------------------
  # Storage
  # -------------------------------------------------------

  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type          = var.storage_type

  storage_encrypted = var.storage_encrypted
  kms_key_id        = var.kms_key_id


  # -------------------------------------------------------
  # Database
  # -------------------------------------------------------

  db_name = var.database_name
  port    = var.port


  # -------------------------------------------------------
  # Master Password / Secrets Manager
  # -------------------------------------------------------

  manage_master_user_password   = true
  master_user_secret_kms_key_id = var.master_user_secret_kms_key_id


  # -------------------------------------------------------
  # Master User
  # -------------------------------------------------------

  username = var.master_username


  # -------------------------------------------------------
  # Networking
  # -------------------------------------------------------

  db_subnet_group_name = aws_db_subnet_group.this.name

  vpc_security_group_ids = [
    aws_security_group.rds.id
  ]

  publicly_accessible = var.publicly_accessible


  # -------------------------------------------------------
  # Availability
  # -------------------------------------------------------

  multi_az = var.multi_az


  # -------------------------------------------------------
  # Backup
  # -------------------------------------------------------

  backup_retention_period = var.backup_retention_period
  backup_window           = var.backup_window
  maintenance_window      = var.maintenance_window


  # -------------------------------------------------------
  # Deletion Protection
  # -------------------------------------------------------

  deletion_protection = var.deletion_protection

  skip_final_snapshot       = var.skip_final_snapshot
  final_snapshot_identifier = var.final_snapshot_identifier


  # -------------------------------------------------------
  # Monitoring
  # -------------------------------------------------------

  monitoring_interval = var.monitoring_interval
  monitoring_role_arn = var.monitoring_role_arn


  # -------------------------------------------------------
  # Performance Insights
  # -------------------------------------------------------

  #  performance_insights_enabled          = var.performance_insights_enabled
  #performance_insights_kms_key_id       = var.performance_insights_kms_key_id
  # performance_insights_retention_period = var.performance_insights_retention_period
  performance_insights_enabled           = false
  performance_insights_kms_key_id        = null

  # -------------------------------------------------------
  # CloudWatch Logs
  # -------------------------------------------------------

  enabled_cloudwatch_logs_exports = var.enabled_cloudwatch_logs_exports


  # -------------------------------------------------------
  # Parameter Group
  # -------------------------------------------------------

  parameter_group_name = var.parameter_group_name


  # -------------------------------------------------------
  # Updates
  # -------------------------------------------------------

  auto_minor_version_upgrade = var.auto_minor_version_upgrade
  apply_immediately          = var.apply_immediately


  # -------------------------------------------------------
  # Tags
  # -------------------------------------------------------

  tags = var.tags


  # -------------------------------------------------------
  # KMS Grant Dependency
  # -------------------------------------------------------

  depends_on = [
    aws_kms_grant.rds
  ]
}
