locals {
  account_name            = "tfs-infra-cam"
  deployment_session_name = "Terraform-Deployment"

  plan_role_arn  = "arn:aws:iam::account_name:role/tfs-cam-terraform-plan-role"
  apply_role_arn = "arn:aws:iam::account_name:role/aws-tfs-terraform-infra-kam-role"
}

