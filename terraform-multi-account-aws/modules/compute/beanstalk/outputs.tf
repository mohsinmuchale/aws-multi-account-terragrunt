data "aws_caller_identity" "verify_role" {}

output "active_terraform_role" {
  value = data.aws_caller_identity.verify_role.arn
}

output "application_name" {
  description = "Elastic Beanstalk application name"
  value       = aws_elastic_beanstalk_application.this.name
}

output "application_arn" {
  description = "Elastic Beanstalk application ARN"
  value       = aws_elastic_beanstalk_application.this.arn
}

output "environment_name" {
  description = "Elastic Beanstalk environment name"
  value       = aws_elastic_beanstalk_environment.this.name
}

output "environment_id" {
  description = "Elastic Beanstalk environment ID"
  value       = aws_elastic_beanstalk_environment.this.id
}

output "environment_arn" {
  description = "Elastic Beanstalk environment ARN"
  value       = aws_elastic_beanstalk_environment.this.arn
}

output "endpoint_url" {
  description = "Elastic Beanstalk environment endpoint URL"
  value       = aws_elastic_beanstalk_environment.this.endpoint_url
}

output "cname" {
  description = "Elastic Beanstalk environment CNAME"
  value       = aws_elastic_beanstalk_environment.this.cname
}

output "ec2_role_arn" {
  description = "EC2 IAM role ARN"
  value       = aws_iam_role.eb_ec2.arn
}

output "instance_profile_name" {
  description = "EC2 IAM instance profile name"
  value       = aws_iam_instance_profile.eb_ec2.name
}

output "service_role_arn" {
  description = "Elastic Beanstalk service role ARN"
  value       = aws_iam_role.eb_service.arn
}
