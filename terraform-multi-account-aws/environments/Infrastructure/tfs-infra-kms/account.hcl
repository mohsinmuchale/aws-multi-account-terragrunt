locals {
  account_name            = "tfs-infra-kms"
  deployment_session_name = "Terraform-Runner-Execution"

  plan_role_arn  = "arn:aws:iam::account_name:role/tfs-kms-terraform-plan-role"
  apply_role_arn = "arn:aws:iam::account_name:role/tfs-Terraform-KMS-Execution-Role"
}
