variable "application_name" {
  description = "Elastic Beanstalk application name"
  type        = string
}

#added_new to append
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
}

variable "environment_name" {
  description = "Elastic Beanstalk environment name"
  type        = string
}

variable "platform" {
  description = "Elastic Beanstalk platform"
  type        = string
  default     = "64bit Amazon Linux 2023 v4.13.7 running Docker"
}

variable "vpc_id" {
  description = "VPC ID"
  type        = string
}

variable "instance_subnets" {
  description = "Private subnets for Elastic Beanstalk EC2 instances"
  type        = list(string)
}

variable "load_balancer_subnets" {
  description = "Subnets for Elastic Beanstalk Application Load Balancer"
  type        = list(string)
}

variable "load_balancer_scheme" {
  description = "ALB scheme: internet-facing or internal"
  type        = string
  default     = "internet-facing"

  validation {
    condition = contains(
      ["internet-facing", "internal"],
      var.load_balancer_scheme
    )

    error_message = "load_balancer_scheme must be either 'internet-facing' or 'internal'."
  }
}

variable "instance_types" {
  description = "EC2 instance types used by Elastic Beanstalk"
  type        = list(string)

  default = [
    "t3.large",
    "m6i.large"
  ]
}

variable "min_instances" {
  description = "Minimum number of EC2 instances"
  type        = number
  default     = 1
}

variable "max_instances" {
  description = "Maximum number of EC2 instances"
  type        = number
  default     = 2
}

variable "health_check_path" {
  description = "ALB health check path"
  type        = string
  default     = "/"
}

variable "environment_variables" {
  description = "Elastic Beanstalk environment variables"
  type        = map(string)
  default     = {}
}

variable "managed_updates_enabled" {
  description = "Enable Elastic Beanstalk managed platform updates"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags applied to Elastic Beanstalk resources"
  type        = map(string)
  default     = {}
}

variable "root_volume_size" {
  description = "Root EBS volume size in GB"
  type        = number
  default     = 20
}

variable "root_volume_iops" {
  description = "GP3 root EBS volume IOPS"
  type        = number
  default     = 3000
}

variable "root_volume_throughput" {
  description = "GP3 root EBS volume throughput in MiB/s"
  type        = number
  default     = 125
}



variable "certificate_arn" {
  description = "ACM certificate ARN for the Application Load Balancer"
  type        = string
  default     = null
}

variable "alb_ports" {
  description = "Ports exposed by the Elastic Beanstalk ALB"
  type        = set(number)
  default     = [80, 443]
}

variable "alb_ingress_cidr_blocks" {
  description = "CIDR blocks allowed to access the ALB"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "ec2_application_ports" {
  description = "Application ports allowed from the ALB to EC2"
  type        = set(number)
  default     = []
}

variable "update_level" {
  description = "Level of update to apply during managed platform updates (minor or patch)"
  type        = string
  default     = "minor"
}

variable "preferred_start_time" {
  description = "Maintenance window for managed updates (Format: DDD:hh:mm in UTC)"
  type        = string
  default     = "Sun:10:00"
}



variable "autoscaling_role_arn" {
  description = "Auto Scaling service-linked role ARN"
  type        = string
}

variable "kms_key_arn" {
  description = "KMS key ARN used for EBS encryption"
  type        = string
}

variable "database_port" {
  type        = number
  default     = 3306
  description = "Database port (3306 for MySQL/Aurora)"
}

variable "allowed_cidr_blocks" {
  type        = list(string)
  default     = []
  description = "List of VPC CIDR blocks allowed to access RDS"
}

variable "ec2_security_group_id" {
  type        = string
  default     = null
  description = "Security Group ID of EC2 instances allowed to access RDS"
}

variable "enable_spot" {
  description = "Enable Spot instances"
  type        = bool
  default     = false
}
variable "deployment_bucket_name" {
  description = "The S3 bucket used for Beanstalk deployments"
  type        = string
}

variable "tekton_role_name" {
  description = "The IAM role name for Tekton deployments"
  type        = string
}
variable "option_settings" {
  description = "Optional extra Elastic Beanstalk option settings"
  type = list(object({
    namespace = string
    name      = string
    value     = string
  }))
  default = []
}
