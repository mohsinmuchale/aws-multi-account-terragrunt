variable "kms_keys" {
  description = "Map of KMS keys and their configurations"
  type = map(object({
    description = string
    policy_json = string
    multi_region = optional(bool, true)
  }))
  default = {}
}
variable "tags" {
  type    = map(string)
  default = {}
}

