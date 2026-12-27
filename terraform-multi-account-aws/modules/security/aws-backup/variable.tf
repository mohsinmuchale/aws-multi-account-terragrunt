variable "vault_name" {
  description = "Name of the local backup vault"
  type        = string
}

variable "vault_kms_key_arn" {
  description = "ARN of the Central KMS key used to encrypt backups"
  type        = string
}

variable "create_iam_role" {
  description = "Whether to create the AWS Backup IAM role"
  type        = bool
  default     = true
}

variable "iam_role_name" {
  description = "Name of the IAM role to create"
  type        = string
  default     = "aws-backup-service-role"
}

variable "plan_name" {
  description = "Name of the backup plan"
  type        = string
  default     = ""
}

variable "rules" {
  description = "List of backup rules (schedules, retention, and cross-account copies)"
  type        = any
  default     = []
}

variable "selections" {
  description = "List of tag-based resource selections"
  type        = any
  default     = []
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}

variable "vault_policy" {
  description = "The JSON policy for the Backup Vault (used for cross-account access)"
  type        = string
  default     = null
}

variable "enable_vault_lock" {
  description = "Enable Vault Lock for the backup vault"
  type        = bool
  default     = false
}

#variable "vault_lock_configuration" {
#  description = "Configuration for the Vault Lock"
#  type = object({
#    changeable_for_days = number
#    min_retention_days  = number
#    max_retention_days  = number
#  })
#  default = null
#}
