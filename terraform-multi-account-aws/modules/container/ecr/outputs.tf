data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "repository_url" {
  description = "Full URL of the ECR repository (used for docker push/pull)"
  value       = aws_ecr_repository.this.repository_url
}

output "repository_arn" {
  description = "ARN of the ECR repository"
  value       = aws_ecr_repository.this.arn
}

output "repository_name" {
  description = "Name of the ECR repository"
  value       = aws_ecr_repository.this.name
}

output "registry_id" {
  description = "Registry ID (AWS account ID) the repository belongs to"
  value       = aws_ecr_repository.this.registry_id
}

output "lifecycle_policy_applied" {
  description = "Whether a lifecycle policy was attached to this repository"
  value       = local.lifecycle_policy_enabled
}

