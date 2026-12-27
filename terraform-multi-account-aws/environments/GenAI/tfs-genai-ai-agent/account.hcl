locals {
  account_name            = "tfs-genai-ai-agent"
  deployment_session_name = "Terraform-Deployment"

  plan_role_arn  = "arn:aws:iam::account_number:role/tfs-genai-ai-agent-terraform-plan-role"
  apply_role_arn = "arn:aws:iam::account_number:role/tfs-genai-ai-agent"
}

