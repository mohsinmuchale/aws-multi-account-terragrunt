variable "role_name" {
  description = "IAM role name"
  type        = string
}

variable "description" {
  description = "IAM role description"
  type        = string
  default     = null
}

variable "assume_role_policy" {
  description = "IAM role trust policy"
  type        = string
}

variable "inline_policies" {
  description = "Map of inline IAM policies"
  type        = map(string)
  default     = {}
}

variable "policy_arns" {
  description = "IAM managed policy ARNs"
  type        = set(string)
  default     = []
}

variable "max_session_duration" {
  description = "Maximum session duration"
  type        = number
  default     = 3600
}

variable "tags" {
  description = "Tags for IAM role"
  type        = map(string)
  default     = {}
}