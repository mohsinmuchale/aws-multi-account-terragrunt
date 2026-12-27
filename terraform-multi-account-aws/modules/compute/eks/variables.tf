# --- Cluster ---
variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}
variable "cluster_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
}

variable "allowed_security_group_cidrs" {
  description = "List of CIDRs allowed to connect to the EKS Cluster API (e.g., VPN, Peered VPCs)"
  type        = list(string)
  default     = []
}

# --- Networking ---
variable "vpc_id" {
  description = "VPC ID for the cluster"
  type        = string
}
variable "subnet_ids" {
  description = "List of private subnet IDs for cluster and nodes"
  type        = list(string)
}
# ---- new subnet ----
variable "new_subnet_ids" {
  description = "List of 3 new private subnet IDs added to the VPC"
  type        = list(string)
  default     = []
}


# --- SRE Node Group ---
variable "sre_instance_type" {
  description = "Instance type for SRE nodes"
  type        = string
}
variable "sre_desired_capacity" {
  description = "Desired node count for SRE nodes"
  type        = number
}
variable "sre_min_capacity" {
  description = "Min node count for SRE nodes"
  type        = number
}
variable "sre_max_capacity" {
  description = "Max node count for SRE nodes"
  type        = number
}
variable "sre_volume_size" {
  description = "EBS volume size for SRE nodes"
  type        = number
}
variable "sre_node_labels" {
  description = "Kubernetes labels for SRE nodes"
  type        = map(string)
}

# --- app Node Group ---
variable "app_instance_types" {
  description = "Instance type for app nodes"
  type        = list(string)
}
variable "app_desired_capacity" {
  description = "Desired node count for app nodes"
  type        = number
}
variable "app_min_capacity" {
  description = "Min node count for app nodes"
  type        = number
}
variable "app_max_capacity" {
  description = "Max node count for app nodes"
  type        = number
}
variable "app_volume_size" {
  description = "EBS volume size for app nodes"
  type        = number
}
variable "app_node_labels" {
  description = "Kubernetes labels for app nodes"
  type        = map(string)
}



# --- SSH Key ---
#variable "key_name" {
#  description = "SSH key name for nodes"
#  type        = string
#}

# --- Authentication ---
variable "sre_admin_role_arn" {
  description = "IAM Role ARN for SRE Admin access"
  type        = string
}
#variable "sre_power_role_arn" {
#  description = "IAM Role ARN for SRE Power User access"
#  type        = string
#}
variable "lead_role_arn" {
  description = "IAM Role ARN for Lead access"
  type        = string
}
#variable "qa_role_arn" {
#  description = "IAM Role ARN for QA access"
#  type        = string
#}
#variable "dev_role_arn" {
#  description = "IAM Role ARN for Dev access"
#  type        = string
#}
#variable "platform_role_arn" {
#  description = "IAM Role ARN for the Platform Team"
#  type        = string
#}

# --- KMS Policy ARNs ---
variable "terraform_role_arn" {
  description = "ARN for the main Terraform IAM role"
  type        = string
}
variable "admin_sso_role_arn" {
  description = "ARN for the AWS AdministratorAccess SSO role"
  type        = string
}
variable "eks_nodegroup_service_role_arn" {
  description = "ARN for the EKS NodeGroup service role"
  type        = string
}
variable "autoscaling_service_role_arn" {
  description = "ARN for the AutoScaling service role"
  type        = string
}
variable "eks_service_role_arn" {
  description = "ARN for the EKS service role"
  type        = string
}

# --- Tags ---
variable "TAGS" {
  description = "Map of tags to apply to all resources"
  type        = map(string)
}

# --- Velero s3 bucket name ---
variable "velero_s3_bucket_name" {
  description = "Name of the existing S3 bucket for Velero backups"
  type        = string
}

variable "external_kms_key_arn" {
  type        = string
  description = "The absolute ARN of the Customer Managed Key deployed in the Central KMS Account"
}

variable "firehose_stream_arn" {
  type        = string
  default     = null
  description = "ARN of the Kinesis Firehose delivery stream for EKS control plane logs"
}
