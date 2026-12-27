# 1. The Secret "Shell" (The Safe)
resource "aws_secretsmanager_secret" "this" {
  for_each                = var.secrets
  name                    = each.value.name
  description             = each.value.description
  kms_key_id              = each.value.kms_key_arn
  recovery_window_in_days = each.value.recovery_window_in_days

  tags = merge(
    {
      Environment  = var.environment
      "Managed By" = "Terragrunt"
    },
    each.value.tags
  )
}

# 2. The Secret Value (The Gold)
resource "aws_secretsmanager_secret_version" "this" {
  for_each      = var.secrets
  secret_id     = aws_secretsmanager_secret.this[each.key].id
  
  # This only sets the value on day one. 
  secret_string = each.value.initial_value

  # PRODUCTION GUARDRAIL: Never overwrite the secret if a human/app has updated it in AWS!
  lifecycle {
    ignore_changes = [secret_string]
  }
}
