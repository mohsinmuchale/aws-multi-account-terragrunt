locals {
  account_name            = "tfs-workload-saas-india-non-prod-dcb"
  deployment_session_name = "Terraform-Deployment"

  plan_role_arn  = "arn:aws:iam::account_name:role/tfs-banca-uat-terraform-plan-role"
  apply_role_arn = "arn:aws:iam::account_name:role/tfs-workload-saas-india-non-prod-dcb-role"
}
