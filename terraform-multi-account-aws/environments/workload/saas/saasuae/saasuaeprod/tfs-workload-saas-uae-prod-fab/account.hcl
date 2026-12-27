locals {
  account_name            = "tfs-workload-turtlemint-prod-turtle-corporate"
  deployment_session_name = "Terraform_Deployment"

  plan_role_arn  = "arn:aws:iam::account_name:role/tfs-fab-prod-terraform-plan-role"
  apply_role_arn = "arn:aws:iam::account_name:role/tfs-workload-saas-uae-prod-fab-role"
}
