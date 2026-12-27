output "cloudfront_distribution_domain_name" {
  description = "The target domain name to give to the insurer for CNAME creation"
  value       = aws_cloudfront_distribution.main.domain_name
}

output "cloudfront_distribution_id" {
  description = "The ID of the CloudFront distribution (needed for cache invalidations)"
  value       = aws_cloudfront_distribution.main.id
}

data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}
