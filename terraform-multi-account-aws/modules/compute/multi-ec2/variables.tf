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
  description = "Map of EC2 instances/groups to create."
  type = map(object({
    instance_name           = string
    ami_id                  = string
    instance_type           = string
    volume_size             = number
    vpc_id                  = string
    subnet_id               = optional(string, null)
    subnet_ids              = optional(list(string), [])
    instance_count          = optional(number, 1)
    tags                    = optional(map(string), {})
    disable_api_termination = optional(bool, false)
    iam_instance_profile    = optional(string, null)

    # Fine-grained overrides per node index ("1", "2", "3")
    node_overrides = optional(map(object({
      instance_name           = optional(string) # Custom Name support
      ami_id                  = optional(string)
      instance_type           = optional(string)
      volume_size             = optional(number)
      subnet_id               = optional(string)
      tags                    = optional(map(string))
      disable_api_termination = optional(bool)
      iam_instance_profile    = optional(string)
    })), {})

    security_group = object({
      ingress = list(object({
        description     = optional(string, "")
        from_port       = number
        to_port         = number
        protocol        = string
        cidr_blocks     = optional(list(string), [])
        security_groups = optional(list(string), [])
      }))
      egress = list(object({
        description     = optional(string, "")
        from_port       = number
        to_port         = number
        protocol        = string
        cidr_blocks     = optional(list(string), [])
        security_groups = optional(list(string), [])
      }))
    })
  }))
}
