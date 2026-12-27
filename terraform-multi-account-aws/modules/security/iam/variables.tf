variable "environment" {
  type        = string
  description = "Target environment name (e.g. tfs-sandbox-sre)"
}

variable "custom_managed_policies" {
  description = "Map of standalone Customer Managed Policies to create."
  type = map(object({
    name        = string
    description = optional(string, "")
    policy_file = string 
    tags        = optional(map(string), {})
  }))
  default = {}
}

variable "roles" {
  description = "Map of IAM roles to create and manage."
  type = map(object({
    role_name               = string
    description             = optional(string, "")
    trust_policy_file       = string 
    max_session_duration    = optional(number, 3600)
    create_instance_profile = optional(bool, false)
    aws_managed_policy_arns = optional(list(string), [])
    custom_policy_arns      = optional(list(string), [])
    inline_policies         = optional(map(string), {}) 
    tags                    = optional(map(string), {})
  }))
  default = {}
}
