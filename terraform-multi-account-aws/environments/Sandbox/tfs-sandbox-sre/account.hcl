locals {
  account_name            = "tfs-sandbox-sre"
  deployment_session_name = "Terragrunt-Deployment"

  plan_role_arn  = "arn:aws:iam::account_name:role/tfs-sandbox-terraform-plan-role"
  apply_role_arn = "arn:aws:iam::account_name:role/aws-tfs-terraform-sandbox-role"
}

