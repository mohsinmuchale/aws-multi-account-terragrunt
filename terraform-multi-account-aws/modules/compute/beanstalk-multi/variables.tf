variable "environments" {
  description = "Map of Beanstalk applications to deploy"
  type = map(object({
    application_name      = string
    environment_name      = string
    load_balancer_scheme  = string
    load_balancer_subnets = list(string)
    instance_subnets       = list(string)
    instance_types        = optional(list(string))
    min_instances         = optional(number)
    max_instances         = optional(number)
    environment_variables = optional(map(string), {})
    tags                  = optional(map(string), {})
    health_check_path     = optional(string)
    deployment_bucket_name = string
    tekton_role_name       = string
    option_settings = optional(list(object({
      namespace = string
      name      = string
      value     = string
    })), [])
  }))
}

variable "platform" { 
type = string
}
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.170.0.0/16"
}
variable "vpc_id" {
type = string
}
variable "certificate_arn" {
type = string
}
variable "instance_types" {
type = list(string)
}
variable "min_instances" {
type = number 
}
variable "max_instances" {
type = number
}
variable "root_volume_size" {
type = number
}
variable "root_volume_iops" {
type = number
}
variable "root_volume_throughput" {
type = number
}
variable "kms_key_arn" {
type = string
}
variable "autoscaling_role_arn" {
type = string
}
variable "health_check_path" {
type = string
}
variable "managed_updates_enabled" {
type = bool
}
variable "update_level" {
type = string
}
variable "preferred_start_time" {
type = string
}
variable "alb_ports" {
type = list(number)
}
variable "ec2_application_ports" {
type = list(number)
}
variable "tags" {
type = map(string)
default = {}
}
variable "environment_variables" {
type = map(string)
default = {}
}
variable "enable_spot" {
  description = "Enable Spot instances"
  type        = bool
  default     = false
}

