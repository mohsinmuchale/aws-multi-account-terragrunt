
variable "vpc_name" {
  description = "VPC name"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
}

variable "az_count" {
  description = "Number of availability zones to use"
  type        = number

  validation {
    condition     = var.az_count >= 1 && var.az_count <= 6
    error_message = "az_count must be between 1 and 6."
  }
}

# =========================================================
# Subnets
# =========================================================

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = []
}

variable "private_app_subnet_cidrs" {
  description = "CIDR blocks for private application subnets"
  type        = list(string)
  default     = []
}

variable "private_db_subnet_cidrs" {
  description = "CIDR blocks for private database subnets"
  type        = list(string)
  default     = []
}

variable "subnet_prefix" {
  description = "Subnet prefix name"
  type        = string
}



# =========================================================
# VPC Endpoints
# =========================================================

variable "enable_vpc_endpoints" {
  description = "Create security group for interface VPC endpoints"
  type        = bool
  default     = true
}

variable "enable_s3_endpoint" {
  description = "Enable S3 Gateway VPC endpoint"
  type        = bool
  default     = true
}

variable "enable_dynamodb_endpoint" {
  description = "Enable DynamoDB Gateway VPC endpoint"
  type        = bool
  default     = false
}


variable "enable_logs_endpoint" {
  description = "Enable CloudWatch Logs Interface VPC endpoint"
  type        = bool
  default     = false
}

variable "enable_kms_endpoint" {
  description = "Enable KMS Interface VPC endpoint"
  type        = bool
  default     = false
}

variable "enable_secretsmanager_endpoint" {
  description = "Enable Secrets Manager Interface VPC endpoint"
  type        = bool
  default     = false
}


variable "enable_ssm_core_endpoints" {
  description = "Enable all 3 mandatory SSM Interface endpoints (ssm, ssmmessages, ec2messages)"
  type        = bool
  default     = false
}

variable "enable_ecr_pull_endpoints" {
  description = "Enable mandatory ECR Interface endpoints (ecr.api, ecr.dkr). S3 Gateway endpoint must also be enabled."
  type        = bool
  default     = false
}


variable "endpoint_subnet_type" {
  description = "Subnet type for interface endpoints"
  type        = string
  default     = "private_app"

  validation {
    condition = contains(
      ["private_app", "private_db"],
      var.endpoint_subnet_type
    )

    error_message = "endpoint_subnet_type must be private_app or private_db."
  }
}

# =========================================================
# Tags
# =========================================================

variable "tags" {
  description = "Additional tags for all VPC resources"
  type        = map(string)
  default     = {}
}

# Add this alongside your other variables
variable "nat_gateway_count" {
  description = "Number of NAT Gateways to create (e.g., 1, 2, or 3). They will be placed in separate AZs."
  type        = number
  default     = 1
}

variable "ig_for_db_subnet" {
  description = "If true, attach the Internet Gateway route to the DB subnets. If false, DB subnets remain isolated with no internet access."
  type        = bool
  default     = false
}
