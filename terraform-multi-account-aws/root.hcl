# Enforce the exact Terragrunt version
terragrunt_version_constraint = "= 1.1.1"

locals {
  # 1. Look down the path from where execution started, find the nearest hcl files, and parse them
  account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl"))
  region_vars  = read_terragrunt_config(find_in_parent_folders("region.hcl"))

  # 2. Extract values into local variables for clean access
  account_name            = local.account_vars.locals.account_name
  deployment_session_name = local.account_vars.locals.deployment_session_name
  aws_region              = local.region_vars.locals.aws_region
  
  command     = get_terraform_command()
  plan_role   = local.account_vars.locals.plan_role_arn
  apply_role  = local.account_vars.locals.apply_role_arn
  target_role = local.command == "plan" ? local.plan_role : local.apply_role


  global_tags = {
    ManagedBy = "Terraform"
    Owner     = "SRE"
  }
}

# 3. Dynamically inject the exact Terraform and Provider versions
generate "versions" {
  path      = "versions_override.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
terraform {
  required_version = "= 1.16.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 6.70.0"
    }
  }
}
EOF
}

# 4. Dynamically inject the provider configuration into the deployment environment
generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<EOF
provider "aws" {
  region = "${local.aws_region}"

  assume_role {
    role_arn     = "${local.target_role}"
    session_name = "${local.deployment_session_name}"
  }
  default_tags {
    tags = ${jsonencode(local.global_tags)}
  }
}
EOF
}

# 5. Dynamically inject the backend state mapping block
remote_state {
  backend = "s3"
  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }
  config = {
    bucket       = "<state-files-bucket>>"
    key          = "${path_relative_to_include()}/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    kms_key_id   = "<kms-key-of-the-stat-file-s3-bucket>>"
    use_lockfile = true
  }
}
