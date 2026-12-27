locals {
  account_name            = "tfs-security-log-archive"
  deployment_session_name = "Terraform_Deployment"

  plan_role_arn  = "arn:aws:iam::account_name:role/tfs-log-archive-terraform-plan-role"
  apply_role_arn = "arn:aws:iam::account_name:role/tfs-security-iac-runner-role"
}
