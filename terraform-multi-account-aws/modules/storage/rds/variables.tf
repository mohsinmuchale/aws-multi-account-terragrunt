# =========================================================
# RDS
# =========================================================

variable "identifier" {
  description = "RDS instance identifier"
  type        = string
}

variable "engine" {
  description = "RDS database engine"
  type        = string

  validation {
    condition = contains(
      ["mysql", "postgres", "mariadb"],
      var.engine
    )

    error_message = "Engine must be mysql, postgres, or mariadb."
  }
}

variable "engine_version" {
  description = "RDS engine version"
  type        = string
}

variable "instance_class" {
  description = "RDS instance class"
  type        = string
}

# =========================================================
# Storage
# =========================================================

variable "allocated_storage" {
  description = "Initial storage size in GB"
  type        = number
}

variable "max_allocated_storage" {
  description = "Maximum storage size in GB"
  type        = number
  default     = 0
}

variable "storage_type" {
  description = "RDS storage type"
  type        = string
  default     = "gp3"
}

variable "storage_encrypted" {
  description = "Enable RDS storage encryption"
  type        = bool
  default     = true
}

variable "kms_key_id" {
  description = "KMS key ARN used for RDS storage encryption"
  type        = string
}

# =========================================================
# Database
# =========================================================

variable "database_name" {
  description = "Initial database name"
  type        = string
  default     = null
}

variable "port" {
  description = "Database port"
  type        = number

  validation {
    condition     = var.port > 0 && var.port <= 65535
    error_message = "Port must be between 1 and 65535."
  }
}

variable "master_username" {
  description = "RDS master username"
  type        = string
}

# =========================================================
# RDS Managed Master Password
# =========================================================

variable "manage_master_user_password" {
  description = "Allow RDS to generate and manage the master password in Secrets Manager"
  type        = bool
  default     = true
}

variable "master_user_secret_kms_key_id" {
  description = "KMS key ARN used to encrypt the RDS-managed Secrets Manager secret"
  type        = string
  default     = null
}

# =========================================================
# VPC
# =========================================================

variable "vpc_id" {
  description = "VPC ID where RDS security group will be created"
  type        = string
}

# =========================================================
# DB Subnet Group
# =========================================================

variable "db_subnet_group_name" {
  description = "Name of the RDS DB subnet group"
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for the DB subnet group"
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "At least two subnet IDs are required for the DB subnet group."
  }
}

# =========================================================
# Security Group
# =========================================================

variable "security_group_name" {
  description = "RDS security group name"
  type        = string
}

variable "security_group_description" {
  description = "RDS security group description"
  type        = string
  default     = "Security group for RDS"
}

variable "ingress_rules" {
  description = "Ingress rules for the RDS security group"

  type = list(object({
    description              = string
    from_port                = number
    to_port                  = number
    protocol                 = string
    cidr_ipv4                = optional(string)
    source_security_group_id = optional(string)
  }))

  default = []

  validation {
    condition = alltrue([
      for rule in var.ingress_rules :
      (
        (try(rule.cidr_ipv4, null) != null &&
          try(rule.source_security_group_id, null) == null) ||
        (try(rule.cidr_ipv4, null) == null &&
          try(rule.source_security_group_id, null) != null)
      )
    ])

    error_message = "Each ingress rule must specify exactly one of cidr_ipv4 or source_security_group_id."
  }
}

# =========================================================
# Networking
# =========================================================

variable "publicly_accessible" {
  description = "Whether RDS should be publicly accessible"
  type        = bool
  default     = false
}

# =========================================================
# Multi AZ
# =========================================================

variable "multi_az" {
  description = "Enable Multi-AZ"
  type        = bool
  default     = false
}

# =========================================================
# Backup
# =========================================================

variable "backup_retention_period" {
  description = "Number of days to retain automated backups"
  type        = number
  default     = 7
}

variable "backup_window" {
  description = "Daily backup window"
  type        = string
  default     = null
}

variable "maintenance_window" {
  description = "Weekly maintenance window"
  type        = string
  default     = null
}

# =========================================================
# Deletion
# =========================================================

variable "deletion_protection" {
  description = "Enable deletion protection"
  type        = bool
  default     = true
}

variable "skip_final_snapshot" {
  description = "Skip final snapshot when RDS is destroyed"
  type        = bool
  default     = false
}

variable "final_snapshot_identifier" {
  description = "Final snapshot identifier"
  type        = string
  default     = null
}

# =========================================================
# Monitoring
# =========================================================

variable "monitoring_interval" {
  description = "Enhanced monitoring interval"
  type        = number
  default     = 0
}

variable "monitoring_role_arn" {
  description = "IAM role ARN used for enhanced monitoring"
  type        = string
  default     = null
}

# =========================================================
# Performance Insights
# =========================================================

variable "performance_insights_enabled" {
  description = "Enable Performance Insights"
  type        = bool
  default     = false
}

variable "performance_insights_kms_key_id" {
  description = "KMS key ARN used for Performance Insights"
  type        = string
  default     = null
}

variable "performance_insights_retention_period" {
  description = "Performance Insights retention period"
  type        = number
  default     = 7
}

# =========================================================
# CloudWatch
# =========================================================

variable "enabled_cloudwatch_logs_exports" {
  description = "CloudWatch log exports"
  type        = list(string)
  default     = []
}

# =========================================================
# Parameter Group
# =========================================================

variable "parameter_group_name" {
  description = "Existing RDS parameter group"
  type        = string
  default     = null
}

# =========================================================
# Updates
# =========================================================

variable "auto_minor_version_upgrade" {
  description = "Enable automatic minor version upgrades"
  type        = bool
  default     = true
}

variable "apply_immediately" {
  description = "Apply changes immediately"
  type        = bool
  default     = false
}

# =========================================================
# Tags
# =========================================================

variable "tags" {
  description = "Tags applied to RDS resources"
  type        = map(string)
  default     = {}
}