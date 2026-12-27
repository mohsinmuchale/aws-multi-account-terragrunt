data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "arn" {
  description = "ARN of the IAM OIDC provider"
  value       = aws_iam_openid_connect_provider.this.arn
}

output "url" {
  description = "URL of the IAM OIDC provider"
  value       = aws_iam_openid_connect_provider.this.url
}
