variable "base_dir" {
  type        = string
  default     = "."
}

variable "environment" {
  type = string
}

variable "kms_key_arn" {
  type = string
}

variable "iam_instance_profile_name" {
  type    = string
  default = "Centralized-SSM-Role-EC2"
}

variable "instances" {
  description = "Map of EC2 instances to create. Key = logical name."
  type = map(object({
    instance_name = string
    ami_id        = string # explicit, user-provided. No auto-resolution, no drift.
    instance_type = string
    volume_size   = number
    vpc_id        = string
    subnet_id     = string
    tags                    = optional(map(string), {})
    disable_api_termination = optional(bool, false)
    iam_instance_profile    = optional(string, null)
    key_name                = optional(string, null)
    is_spot                 = optional(bool, false)
    enable_user_data        = optional(bool, false)
    user_data_script_name   = optional(string, null)

    security_group = object({
      ingress = list(object({
        description = optional(string, "")
        from_port   = number
        to_port     = number
        protocol    = string
        cidr_blocks     = optional(list(string), [])
        security_groups = optional(list(string), [])
      }))
      egress = list(object({
        description = optional(string, "")
        from_port   = number
        to_port     = number
        protocol    = string
        cidr_blocks     = optional(list(string), [])
        security_groups = optional(list(string), [])
      }))
    })
  }))
}
