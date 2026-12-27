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
  vpc_name                 = "tfs-infra-cam"
  subnet_prefix            = "cam"
  az_count                 = 3
  vpc_cidr                 = "10.124.0.0/16"
  public_subnet_cidrs      = ["10.124.40.0/24", "10.124.50.0/24", "10.124.60.0/24"]
  private_app_subnet_cidrs = ["10.124.70.0/24", "10.124.80.0/24", "10.124.90.0/24"]
  private_db_subnet_cidrs  = ["10.124.10.0/24", "10.124.20.0/24", "10.124.30.0/24"]
  nat_gateway_count = 1

  enable_vpc_endpoints = true

  # enable if you want igw for db subnets
  ig_for_db_subnet = false

  # Define which subnet the endpoints shoudl use ( Use "private_db" if want to create endpoint in Db subnet)
  endpoint_subnet_type = "private_app" 

  # If you want any endpoints to be enable just flag it True
  enable_ssm_core_endpoints      = true
  enable_ecr_pull_endpoints      = true
  enable_s3_endpoint             = true   #If you enable for ecr - you must enabled thsi s3 endpoints
  enable_dynamodb_endpoint       = false
  enable_logs_endpoint           = false
  enable_kms_endpoint            = false
  enable_secretsmanager_endpoint = false

  tags = {
    Account      = "tfs-infra-cam"
    BusinessUnit = "Infrastructure"
    Environment  = "Infra"
    CostCenter   = "map-to-budget"
  }
}
