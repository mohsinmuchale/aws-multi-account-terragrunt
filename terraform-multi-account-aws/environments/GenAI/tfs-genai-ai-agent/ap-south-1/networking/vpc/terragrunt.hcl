# 1. Inherit provider and backend generation blocks from the root parent configuration
include "root" {
  path = find_in_parent_folders("root.hcl")
}

# 2. map the central module to execute
terraform {
  source = "../../../../../../modules/networking/vpc-latest"
}

# 3. Supply variables directly to the module without defining variable blocks
inputs = {
  vpc_name                 = "tfs-genai-ai-agent"
  subnet_prefix            = "ai-agent"
  az_count                 = 3
  vpc_cidr                 = "10.220.0.0/16"
  public_subnet_cidrs      = ["10.220.1.0/24", "10.220.2.0/24", "10.220.3.0/24"]
  private_app_subnet_cidrs = ["10.220.112.0/20", "10.220.128.0/20", "10.220.160.0/20"]
  private_db_subnet_cidrs  = ["10.220.208.0/24", "10.220.209.0/24", "10.220.210.0/24"]
  nat_gateway_count = 1

  enable_vpc_endpoints = false

  # enable if you want igw for db subnets
  ig_for_db_subnet = false

  # Define which subnet the endpoints shoudl use ( Use "private_db" if want to create endpoint in Db subnet)
  endpoint_subnet_type = "private_app" 

  # If you want any endpoints to be enable just flag it True
  enable_ssm_core_endpoints      = true
  enable_ecr_pull_endpoints      = false
  enable_s3_endpoint             = false   #If you enable for ecr - you must enabled thsi s3 endpoints
  enable_dynamodb_endpoint       = false
  enable_logs_endpoint           = false
  enable_kms_endpoint            = false
  enable_secretsmanager_endpoint = false

  tags = {
    Account      = "tfs-genai-ai-agent"
    BusinessUnit = "GenAI"
    Environment  = "Infra"
    CostCenter   = "turtlemint"
  }
}
