# =========================================================
# Databases Map
# =========================================================

variable "databases" {
  description = "Map of RDS instances and their unique configurations"
  type = map(object({
    identifier                 = string
    database_name              = string
    master_username            = string
    port                       = number
    instance_class             = string
    allocated_storage          = number
    max_allocated_storage      = number
    db_subnet_group_name       = string
    security_group_name        = string
    security_group_description = optional(string, "Security group for RDS")

    # Networking per DB (Required for independent VPCs)
    vpc_id     = string
    subnet_ids = list(string)

    # IAM auth
    iam_database_authentication_enabled = optional(bool)

    # KMS Keys per DB
    kms_key_arn                   = string
    master_user_secret_kms_key_id = optional(string)
    replica_kms_key_arn           = optional(string)

    # Defaults (Baked into the variable)
    engine                          = optional(string, "mysql")
    engine_version                  = optional(string, "8.4.11")
    storage_type                    = optional(string, "gp3")
    multi_az                        = optional(bool, true)
    backup_retention_period         = optional(number, 7)
    deletion_protection             = optional(bool, false)
    enabled_cloudwatch_logs_exports = optional(list(string), ["audit", "error", "general", "slowquery"])

    tags = map(string)

    ingress_rules = list(object({
      description              = string
      from_port                = number
      to_port                  = number
      protocol                 = string
      cidr_ipv4                = optional(string)
      source_security_group_id = optional(string)
    }))
  }))
}

# =========================================================
# Shared / Root Variables (Defaults added to prevent CLI prompts)
# =========================================================

variable "vpc_id" {
  type    = string
  default = null
}

variable "subnet_ids" {
  type    = list(string)
  default = []
}

variable "kms_key_id" {
  type    = string
  default = null
}

variable "storage_encrypted" {
  type    = bool
  default = true
}

variable "manage_master_user_password" {
  type    = bool
  default = true
}

variable "master_user_secret_kms_key_id" {
  type    = string
  default = null
}

variable "publicly_accessible" {
  type    = bool
  default = false
}

variable "skip_final_snapshot" {
  type    = bool
  default = true
}

variable "backup_window" {
  type    = string
  default = "18:00-19:00"
}

variable "maintenance_window" {
  type    = string
  default = "sun:19:00-sun:20:00"
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "apply_immediately" {
  description = "Apply RDS modifications immediately"
  type        = bool
  default     = true
}

variable "iam_database_authentication_enabled" {
  description = "Enable IAM database authentication"
  type        = bool
  default     = false
}
