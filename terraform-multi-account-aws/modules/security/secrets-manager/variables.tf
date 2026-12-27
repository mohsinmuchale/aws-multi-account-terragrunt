variable "environment" {
  type = string
}

variable "secrets" {
  description = "Map of Secrets Manager resources to create."
  type = map(object({
    name                    = string
    description             = optional(string, "")
    kms_key_arn             = optional(string, null) # If null, uses AWS default aws/secretsmanager key
    recovery_window_in_days = optional(number, 7)    # How long before permanent deletion
    initial_value           = optional(string, "{\"status\": \"pending_manual_update\"}")
    tags                    = optional(map(string), {})
  }))
  default = {}
}
