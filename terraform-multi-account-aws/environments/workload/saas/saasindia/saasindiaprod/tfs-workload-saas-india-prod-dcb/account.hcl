locals {
  account_name            = "BancaEdge"
  deployment_session_name = "Terraform_VPC_Deployment"

  plan_role_arn  = "arn:aws:iam::account_name:role/tfs-workload-saas-india-prod-dcb-plan-role"
  apply_role_arn = "arn:aws:iam::account_name:role/tfs-workload-saas-india-prod-dcb-role"
}
