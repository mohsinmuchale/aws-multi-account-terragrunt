variable "environment" { type = string }
variable "kms_key_arn" { type = string }

# Top-level defaults (Controlled via terragrunt.hcl)
variable "enable_kms_encryption" {
  type    = bool
  default = true
}

variable "enable_cors" {
  type    = bool
  default = false
}

variable "enable_object_lock" {
  type    = bool
  default = false
}

variable "object_lock_days" {
  type    = number
  default = 30
}

variable "buckets" {
  description = "Map of S3 buckets to create."
  type = map(object({
    bucket_name               = string
    enable_versioning         = optional(bool, false)
    enable_lifecycle          = optional(bool, false)
    lifecycle_expiration_days = optional(number, 90)
    
    # Bucket-level overrides
    enable_kms_encryption     = optional(bool, null)
    enable_cors               = optional(bool, null)
    enable_object_lock        = optional(bool, null)
    object_lock_days          = optional(number, null)
    
    bucket_policy             = optional(string, "")
    tags                      = optional(map(string), {})
  }))
}
